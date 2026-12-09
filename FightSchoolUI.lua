--[[
	FightSchoolUI.lua  ·  FightSchoolUI 1.0
	A dark hub interface library for Roblox exploit scripts. No game code, no
	remote calls: the library only draws a window and gives callbacks.

	Usage
	-----
		local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/FightSchoolUI.lua"))()
		local Hub = UI:CreateWindow({
			Title = "FIAS HUB",
			Version = "v1.0.0",
			Keybind = Enum.KeyCode.RightShift,
			Unload = function() print("hub closed") end,
		})

		local combat = Hub:GetCategory("Combat")   -- the nine categories exist already
		local card = combat:CreateCard({ Title = "Aimbot", Desc = "Lock on to a target." })

		card:Toggle({
			Name = "Enable aimbot",
			Desc = "Snap the camera to the closest player.",
			Flag = "AimEnabled",
			Default = false,
			Keybind = Enum.KeyCode.Q,
			Changed = function(value) print("aimbot", value) end,
		})
		card:Slider({ Name = "Field of view", Min = 10, Max = 360, Step = 1, Default = 90, Flag = "AimFov" })
		card:Dropdown({ Name = "Target", Values = { "Nearest", "Lowest health", "Mouse" }, Default = "Nearest", Flag = "AimTarget" })
		card:Button({ Name = "Reset aim settings", Callback = function() Hub:RestoreDefaults() end })

		combat:Feature({ Name = "Auto parry", Default = false, Flag = "AutoParry" })  -- compact row

		Hub:Notify({ Title = "Loaded", Content = "FIAS HUB is ready.", Type = "success" })
		Hub:SetCategory("Combat")
		Hub:SaveConfig()            -- returns a table and writes it to disk if possible
		Hub:LoadConfig(saved)       -- apply a table
		Hub:RestoreDefaults()
		Hub:PrintConfig()           -- print and copy the config

	API
	---
		UI:CreateWindow(options) -> Hub
		UI.Config:Save() / Load(cfg) / Restore() / Print()
		Hub.flags                       -- flags[flag] = value
		Hub:GetCategory(name) / SetCategory(name) / CreateCategory(name, icon)
		Hub:CreateCard(categoryName, opts)   -- shortcut
		Hub:GetFlag(flag) / SetFlag(flag, value) / RestoreDefaults()
		Hub:SaveConfig() / LoadConfig(cfg) / PrintConfig()
		Hub:Notify(opts) / Log(text, level) / ClearConsole() / ToggleConsole(bool)
		Hub:SetVisible(bool) / IsVisible() / Minimize(bool)
		Hub:SetScale(0.7..1.5) / GetScale() / SetBlur(bool) / SetConsoleButton(bool)
		Hub:Destroy()
		Category:CreateCard(opts) / Feature(opts) / GetName() / Select()
		Card:Toggle / Slider / Dropdown / Keybind / Button / Textbox / Label /
		     Divider / Section / ColorPicker
		Every widget option accepts Flag, Default and Changed. Widgets return an
		element with :Get() and :Set(value).
		Keybind chips accept mouse buttons. Values save as tagged tables.

	Behaviour
	---------
		RightShift hides and shows the window. A round chevron at the screen edge
		brings it back. The window drags from the header, resizes from the bottom
		right grip, and remembers both. A second run destroys the first window.
		Every optional executor function (getgenv, setclipboard, writefile,
		readfile, thumbnails) is used only when it exists.
]]

local ENV = (getgenv and getgenv()) or _G
local VERSION = "2.6"

do -- Remove the previous run before it can fight with the new one.
	local ok, old = pcall(function()
		return rawget(ENV, "FightSchoolUI")
	end)
	if ok and type(old) == "table" and type(old.Destroy) == "function" then
		pcall(old.Destroy, old)
	end
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local Lighting = game:GetService("Lighting")

local LP = Players.LocalPlayer
local TOUCH = UIS.TouchEnabled == true

local Theme = {
	Base = Color3.fromRGB(18, 21, 26),
	Panel = Color3.fromRGB(26, 30, 37),
	Sunken = Color3.fromRGB(22, 26, 32),
	Raised = Color3.fromRGB(33, 38, 47),
	Hover = Color3.fromRGB(40, 46, 56),
	Accent = Color3.fromRGB(0, 113, 244),
	AccentDark = Color3.fromRGB(0, 86, 190),
	Text = Color3.fromRGB(236, 239, 243),
	Sub = Color3.fromRGB(150, 159, 170),
	Muted = Color3.fromRGB(110, 119, 131),
	White = Color3.fromRGB(255, 255, 255),
	Success = Color3.fromRGB(64, 196, 120),
	Warn = Color3.fromRGB(240, 180, 60),
	Error = Color3.fromRGB(238, 86, 86),
	Info = Color3.fromRGB(0, 113, 244),
	Font = Enum.Font.Gotham,
	FontMed = Enum.Font.GothamMedium,
	FontBold = Enum.Font.GothamBold,
}

local function warnErr(where, err)
	warn("[FightSchoolUI] " .. tostring(where) .. ": " .. tostring(err))
end

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- Lucide icon assets (icon set: lucide.dev, ISC licence; ids from
-- github.com/ImLiwo/LucidIcons). Each icon is one whole image, so
-- ImageRectSize and ImageRectOffset are always zero.
local LIB_ICONS = {
	["a-arrow-down"] = "rbxassetid://87834851353233",
	["a-arrow-up"] = "rbxassetid://89385437396694",
	["a-large-small"] = "rbxassetid://73183249747960",
	["accessibility"] = "rbxassetid://109960743825561",
	["activity"] = "rbxassetid://137527339160230",
	["activity-square"] = "rbxassetid://126953951117387",
	["air-vent"] = "rbxassetid://111625153433818",
	["airplay"] = "rbxassetid://92171397431531",
	["alarm-check"] = "rbxassetid://130501077167542",
	["alarm-clock"] = "rbxassetid://118636480109240",
	["alarm-clock-check"] = "rbxassetid://70976944787280",
	["alarm-clock-minus"] = "rbxassetid://70856300954858",
	["alarm-clock-off"] = "rbxassetid://110132709107464",
	["alarm-clock-plus"] = "rbxassetid://96736786697131",
	["alarm-minus"] = "rbxassetid://77271404005062",
	["alarm-plus"] = "rbxassetid://128528043300240",
	["alarm-smoke"] = "rbxassetid://76581519928624",
	["album"] = "rbxassetid://112445622428637",
	["alert-circle"] = "rbxassetid://74115333842618",
	["alert-octagon"] = "rbxassetid://138910404523272",
	["alert-triangle"] = "rbxassetid://112102474509324",
	["align-center"] = "rbxassetid://120408521883501",
	["align-center-horizontal"] = "rbxassetid://108597166812858",
	["align-center-vertical"] = "rbxassetid://121154206034694",
	["align-end-horizontal"] = "rbxassetid://99069601868832",
	["align-end-vertical"] = "rbxassetid://117942349521535",
	["align-horizontal-distribute-center"] = "rbxassetid://77482483036009",
	["align-horizontal-distribute-end"] = "rbxassetid://134639979863642",
	["align-horizontal-distribute-start"] = "rbxassetid://134435692726811",
	["align-horizontal-justify-center"] = "rbxassetid://92390581039957",
	["align-horizontal-justify-end"] = "rbxassetid://104340168067575",
	["align-horizontal-justify-start"] = "rbxassetid://78939447794797",
	["align-horizontal-space-around"] = "rbxassetid://80515421591545",
	["align-horizontal-space-between"] = "rbxassetid://114038806348167",
	["align-justify"] = "rbxassetid://92373371786861",
	["align-left"] = "rbxassetid://136554315335959",
	["align-right"] = "rbxassetid://135067010612236",
	["align-start-horizontal"] = "rbxassetid://96834758740744",
	["align-start-vertical"] = "rbxassetid://123458513293976",
	["align-vertical-distribute-center"] = "rbxassetid://90818078154247",
	["align-vertical-distribute-end"] = "rbxassetid://136782098795781",
	["align-vertical-distribute-start"] = "rbxassetid://134480830300767",
	["align-vertical-justify-center"] = "rbxassetid://130298876730417",
	["align-vertical-justify-end"] = "rbxassetid://100777246465864",
	["align-vertical-justify-start"] = "rbxassetid://123693071723398",
	["align-vertical-space-around"] = "rbxassetid://124225977511288",
	["align-vertical-space-between"] = "rbxassetid://81499787439793",
	["ambulance"] = "rbxassetid://103392162911629",
	["ampersand"] = "rbxassetid://76900943277226",
	["ampersands"] = "rbxassetid://86469233094518",
	["anchor"] = "rbxassetid://127378493192461",
	["angry"] = "rbxassetid://79345553086407",
	["annoyed"] = "rbxassetid://104846682265434",
	["antenna"] = "rbxassetid://112766612909532",
	["anvil"] = "rbxassetid://86432599455606",
	["aperture"] = "rbxassetid://139684165362622",
	["app-window"] = "rbxassetid://87635787215081",
	["app-window-mac"] = "rbxassetid://108549782746996",
	["apple"] = "rbxassetid://93203750625654",
	["archive"] = "rbxassetid://137249944163344",
	["archive-restore"] = "rbxassetid://96820254661076",
	["archive-x"] = "rbxassetid://134784309661522",
	["area-chart"] = "rbxassetid://107486186614989",
	["armchair"] = "rbxassetid://104852764227195",
	["arrow-big-down"] = "rbxassetid://134387593103194",
	["arrow-big-down-dash"] = "rbxassetid://125189777214718",
	["arrow-big-left"] = "rbxassetid://79012356613282",
	["arrow-big-left-dash"] = "rbxassetid://132879301629314",
	["arrow-big-right"] = "rbxassetid://90405262165720",
	["arrow-big-right-dash"] = "rbxassetid://121488142481379",
	["arrow-big-up"] = "rbxassetid://95689861013321",
	["arrow-big-up-dash"] = "rbxassetid://106976910180035",
	["arrow-down"] = "rbxassetid://134161790366779",
	["arrow-down-0-1"] = "rbxassetid://140381370510884",
	["arrow-down-1-0"] = "rbxassetid://130494621181478",
	["arrow-down-a-z"] = "rbxassetid://103554859233661",
	["arrow-down-circle"] = "rbxassetid://131404694292521",
	["arrow-down-from-line"] = "rbxassetid://81443516391691",
	["arrow-down-left"] = "rbxassetid://102509297349411",
	["arrow-down-left-from-circle"] = "rbxassetid://73012719459961",
	["arrow-down-left-square"] = "rbxassetid://90976696713068",
	["arrow-down-narrow-wide"] = "rbxassetid://71046418862578",
	["arrow-down-right"] = "rbxassetid://72764732196403",
	["arrow-down-right-from-circle"] = "rbxassetid://97668995487103",
	["arrow-down-right-square"] = "rbxassetid://128499661363473",
	["arrow-down-square"] = "rbxassetid://138838216140198",
	["arrow-down-to-dot"] = "rbxassetid://88868273845458",
	["arrow-down-to-line"] = "rbxassetid://137644743820952",
	["arrow-down-up"] = "rbxassetid://117405374619280",
	["arrow-down-wide-narrow"] = "rbxassetid://75826372885867",
	["arrow-down-z-a"] = "rbxassetid://118359795316087",
	["arrow-left"] = "rbxassetid://90293255250749",
	["arrow-left-circle"] = "rbxassetid://130847257582775",
	["arrow-left-from-line"] = "rbxassetid://77381869318221",
	["arrow-left-right"] = "rbxassetid://112517617090898",
	["arrow-left-square"] = "rbxassetid://135104418905606",
	["arrow-left-to-line"] = "rbxassetid://130252021035812",
	["arrow-right"] = "rbxassetid://134908902120212",
	["arrow-right-circle"] = "rbxassetid://94365145580321",
	["arrow-right-from-line"] = "rbxassetid://107378199607331",
	["arrow-right-left"] = "rbxassetid://111890422557630",
	["arrow-right-square"] = "rbxassetid://115337431423227",
	["arrow-right-to-line"] = "rbxassetid://103829994761864",
	["arrow-up"] = "rbxassetid://104406213770080",
	["arrow-up-0-1"] = "rbxassetid://139178256421912",
	["arrow-up-1-0"] = "rbxassetid://97298977768167",
	["arrow-up-a-z"] = "rbxassetid://97443044644659",
	["arrow-up-circle"] = "rbxassetid://75833692771331",
	["arrow-up-down"] = "rbxassetid://73746166761985",
	["arrow-up-from-dot"] = "rbxassetid://103317134268223",
	["arrow-up-from-line"] = "rbxassetid://101711387260955",
	["arrow-up-left"] = "rbxassetid://103783370700580",
	["arrow-up-left-from-circle"] = "rbxassetid://96382098119619",
	["arrow-up-left-square"] = "rbxassetid://101543880954604",
	["arrow-up-narrow-wide"] = "rbxassetid://122289869517959",
	["arrow-up-right"] = "rbxassetid://115214649052675",
	["arrow-up-right-from-circle"] = "rbxassetid://102906718956851",
	["arrow-up-right-square"] = "rbxassetid://113196521639031",
	["arrow-up-square"] = "rbxassetid://112280252781879",
	["arrow-up-to-line"] = "rbxassetid://135365442561417",
	["arrow-up-wide-narrow"] = "rbxassetid://79052928363256",
	["arrow-up-z-a"] = "rbxassetid://93443333447390",
	["arrows-up-from-line"] = "rbxassetid://140178313470659",
	["asterisk"] = "rbxassetid://107247711733329",
	["at-sign"] = "rbxassetid://94614469252449",
	["atom"] = "rbxassetid://119051552929078",
	["audio-lines"] = "rbxassetid://133487746892141",
	["audio-waveform"] = "rbxassetid://135412900878575",
	["award"] = "rbxassetid://82039875682356",
	["axe"] = "rbxassetid://84931585672806",
	["axis-3d"] = "rbxassetid://83328523632480",
	["baby"] = "rbxassetid://75683742350958",
	["backpack"] = "rbxassetid://76143965140765",
	["badge"] = "rbxassetid://78791133479661",
	["badge-alert"] = "rbxassetid://92904571921902",
	["badge-cent"] = "rbxassetid://110902979965426",
	["badge-check"] = "rbxassetid://76305757263548",
	["badge-dollar-sign"] = "rbxassetid://123225256208806",
	["badge-euro"] = "rbxassetid://82107326159074",
	["badge-help"] = "rbxassetid://83944903318576",
	["badge-indian-rupee"] = "rbxassetid://105958255216505",
	["badge-info"] = "rbxassetid://109792483526167",
	["badge-japanese-yen"] = "rbxassetid://96156476341857",
	["badge-minus"] = "rbxassetid://79191240000290",
	["badge-percent"] = "rbxassetid://129993801535784",
	["badge-plus"] = "rbxassetid://73308743105191",
	["badge-pound-sterling"] = "rbxassetid://104904198937382",
	["badge-russian-ruble"] = "rbxassetid://91738909980749",
	["badge-swiss-franc"] = "rbxassetid://102826901242684",
	["badge-x"] = "rbxassetid://117187082865205",
	["baggage-claim"] = "rbxassetid://119346910227968",
	["ban"] = "rbxassetid://109685306480139",
	["banana"] = "rbxassetid://128374499714074",
	["banknote"] = "rbxassetid://113703117675594",
	["bar-chart"] = "rbxassetid://121570259716677",
	["bar-chart-2"] = "rbxassetid://121452498735866",
	["bar-chart-3"] = "rbxassetid://130626786024244",
	["bar-chart-4"] = "rbxassetid://96221317327213",
	["bar-chart-big"] = "rbxassetid://119295298711810",
	["bar-chart-horizontal"] = "rbxassetid://109235174327898",
	["bar-chart-horizontal-big"] = "rbxassetid://139737497124066",
	["barcode"] = "rbxassetid://78580529416152",
	["baseline"] = "rbxassetid://116347038683714",
	["bath"] = "rbxassetid://89008182357290",
	["battery"] = "rbxassetid://102599812606554",
	["battery-charging"] = "rbxassetid://91402957855599",
	["battery-full"] = "rbxassetid://108407180588179",
	["battery-low"] = "rbxassetid://132416805088817",
	["battery-medium"] = "rbxassetid://139407584675024",
	["battery-warning"] = "rbxassetid://119084304752903",
	["beaker"] = "rbxassetid://100026072450383",
	["bean"] = "rbxassetid://108654318985558",
	["bean-off"] = "rbxassetid://75755103997845",
	["bed"] = "rbxassetid://71982795501399",
	["bed-double"] = "rbxassetid://97693190540435",
	["bed-single"] = "rbxassetid://80557330573152",
	["beef"] = "rbxassetid://93001452038647",
	["beer"] = "rbxassetid://71718925718592",
	["beer-off"] = "rbxassetid://135309228180602",
	["bell"] = "rbxassetid://84691420588185",
	["bell-dot"] = "rbxassetid://100564215426004",
	["bell-electric"] = "rbxassetid://120584905231603",
	["bell-minus"] = "rbxassetid://117849268875449",
	["bell-off"] = "rbxassetid://115540031372596",
	["bell-plus"] = "rbxassetid://85655293455454",
	["bell-ring"] = "rbxassetid://71006419366158",
	["between-horizontal-end"] = "rbxassetid://97454674221809",
	["between-horizontal-start"] = "rbxassetid://122308710081740",
	["between-vertical-end"] = "rbxassetid://73288142609772",
	["between-vertical-start"] = "rbxassetid://96319480553759",
	["bike"] = "rbxassetid://139392597724277",
	["binary"] = "rbxassetid://73887562333653",
	["biohazard"] = "rbxassetid://137351193301090",
	["bird"] = "rbxassetid://78301366757596",
	["bitcoin"] = "rbxassetid://87905951788220",
	["blend"] = "rbxassetid://99774242136996",
	["blinds"] = "rbxassetid://97128563480198",
	["blocks"] = "rbxassetid://116361302503360",
	["bluetooth"] = "rbxassetid://140648462080543",
	["bluetooth-connected"] = "rbxassetid://108047104997672",
	["bluetooth-off"] = "rbxassetid://85384277884353",
	["bluetooth-searching"] = "rbxassetid://88887842293685",
	["bold"] = "rbxassetid://114571598098097",
	["bolt"] = "rbxassetid://134172358414310",
	["bomb"] = "rbxassetid://85112456002145",
	["bone"] = "rbxassetid://110911138031483",
	["book"] = "rbxassetid://74111869099427",
	["book-a"] = "rbxassetid://130683776374615",
	["book-audio"] = "rbxassetid://84765914852101",
	["book-check"] = "rbxassetid://116693733550590",
	["book-copy"] = "rbxassetid://103556293898971",
	["book-dashed"] = "rbxassetid://90144560974060",
	["book-down"] = "rbxassetid://102612840928328",
	["book-headphones"] = "rbxassetid://101847018803943",
	["book-heart"] = "rbxassetid://79225550955168",
	["book-image"] = "rbxassetid://97175021450327",
	["book-key"] = "rbxassetid://78825638323167",
	["book-lock"] = "rbxassetid://136914298397858",
	["book-marked"] = "rbxassetid://130311722822005",
	["book-minus"] = "rbxassetid://111140800790677",
	["book-open"] = "rbxassetid://84762150530577",
	["book-open-check"] = "rbxassetid://100175521109916",
	["book-open-text"] = "rbxassetid://83251408532985",
	["book-plus"] = "rbxassetid://135397977794739",
	["book-text"] = "rbxassetid://96481772943887",
	["book-type"] = "rbxassetid://80135728169729",
	["book-up"] = "rbxassetid://92592832226795",
	["book-up-2"] = "rbxassetid://74123009075829",
	["book-user"] = "rbxassetid://80586093636888",
	["book-x"] = "rbxassetid://75485266769989",
	["bookmark"] = "rbxassetid://137439152875860",
	["bookmark-check"] = "rbxassetid://103743627936816",
	["bookmark-minus"] = "rbxassetid://106761186502279",
	["bookmark-plus"] = "rbxassetid://108572239011289",
	["bookmark-x"] = "rbxassetid://115354177404954",
	["boom-box"] = "rbxassetid://88874304172044",
	["bot"] = "rbxassetid://70979486241131",
	["bot-message-square"] = "rbxassetid://79709292282995",
	["box"] = "rbxassetid://117371753006597",
	["box-select"] = "rbxassetid://106969329058115",
	["boxes"] = "rbxassetid://95055252135506",
	["braces"] = "rbxassetid://92263187057993",
	["brackets"] = "rbxassetid://87406077670628",
	["brain"] = "rbxassetid://116902501990569",
	["brain-circuit"] = "rbxassetid://130830898675113",
	["brain-cog"] = "rbxassetid://76347059769903",
	["brick-wall"] = "rbxassetid://94677898150825",
	["briefcase"] = "rbxassetid://78701740878808",
	["briefcase-business"] = "rbxassetid://83989706459460",
	["briefcase-medical"] = "rbxassetid://101696204417639",
	["bring-to-front"] = "rbxassetid://105016868447258",
	["brush"] = "rbxassetid://113475652218451",
	["bug"] = "rbxassetid://75649814233484",
	["bug-off"] = "rbxassetid://72963988065933",
	["bug-play"] = "rbxassetid://109066688101101",
	["building"] = "rbxassetid://128630485814878",
	["building-2"] = "rbxassetid://97744948701888",
	["bus"] = "rbxassetid://115040051931434",
	["bus-front"] = "rbxassetid://89834398235413",
	["cable"] = "rbxassetid://122718774070506",
	["cable-car"] = "rbxassetid://75378206085314",
	["cake"] = "rbxassetid://88535465840262",
	["cake-slice"] = "rbxassetid://99501344714989",
	["calculator"] = "rbxassetid://107281102048400",
	["calendar"] = "rbxassetid://126460151885084",
	["calendar-check"] = "rbxassetid://116665691227418",
	["calendar-check-2"] = "rbxassetid://128139765113287",
	["calendar-clock"] = "rbxassetid://91678408267921",
	["calendar-days"] = "rbxassetid://83005303274935",
	["calendar-fold"] = "rbxassetid://120622111767156",
	["calendar-heart"] = "rbxassetid://101728896191412",
	["calendar-minus"] = "rbxassetid://97111317408323",
	["calendar-minus-2"] = "rbxassetid://114139960753026",
	["calendar-off"] = "rbxassetid://72690038281381",
	["calendar-plus"] = "rbxassetid://113126930241503",
	["calendar-plus-2"] = "rbxassetid://95708816339251",
	["calendar-range"] = "rbxassetid://85814519406070",
	["calendar-search"] = "rbxassetid://94105486063910",
	["calendar-x"] = "rbxassetid://117555084312063",
	["calendar-x-2"] = "rbxassetid://137455674513711",
	["camera"] = "rbxassetid://114084146151777",
	["camera-off"] = "rbxassetid://101456706369049",
	["candlestick-chart"] = "rbxassetid://99842864833044",
	["candy"] = "rbxassetid://113164012451432",
	["candy-cane"] = "rbxassetid://125416183674924",
	["candy-off"] = "rbxassetid://122702931937344",
	["captions"] = "rbxassetid://105023593632540",
	["captions-off"] = "rbxassetid://75480095441780",
	["car"] = "rbxassetid://91451724283877",
	["car-front"] = "rbxassetid://79993076477613",
	["car-taxi-front"] = "rbxassetid://75623233937291",
	["caravan"] = "rbxassetid://78521421981947",
	["carrot"] = "rbxassetid://71122235024925",
	["case-lower"] = "rbxassetid://95359311197985",
	["case-sensitive"] = "rbxassetid://133603526051277",
	["case-upper"] = "rbxassetid://77340278207531",
	["cassette-tape"] = "rbxassetid://113140472253110",
	["cast"] = "rbxassetid://119573692041871",
	["castle"] = "rbxassetid://104598700669384",
	["cat"] = "rbxassetid://118339348494810",
	["cctv"] = "rbxassetid://84978679477516",
	["check"] = "rbxassetid://86817768619372",
	["check-check"] = "rbxassetid://101885204738917",
	["check-circle"] = "rbxassetid://105979545056636",
	["check-circle-2"] = "rbxassetid://76928915955542",
	["check-square"] = "rbxassetid://135686334400788",
	["check-square-2"] = "rbxassetid://84113739446686",
	["chef-hat"] = "rbxassetid://94153362248387",
	["cherry"] = "rbxassetid://116326418543667",
	["chevron-down"] = "rbxassetid://71457658246709",
	["chevron-down-circle"] = "rbxassetid://130642617728982",
	["chevron-down-square"] = "rbxassetid://84683053234548",
	["chevron-first"] = "rbxassetid://70831710633364",
	["chevron-last"] = "rbxassetid://102556054621077",
	["chevron-left"] = "rbxassetid://102314312897830",
	["chevron-left-circle"] = "rbxassetid://70732746220332",
	["chevron-left-square"] = "rbxassetid://78492542000164",
	["chevron-right"] = "rbxassetid://101007429951147",
	["chevron-right-circle"] = "rbxassetid://87038574131735",
	["chevron-right-square"] = "rbxassetid://119136642030742",
	["chevron-up"] = "rbxassetid://98648581502859",
	["chevron-up-circle"] = "rbxassetid://111681831848531",
	["chevrons-down"] = "rbxassetid://84492998086101",
	["chevrons-down-up"] = "rbxassetid://82103880591342",
	["chevrons-left"] = "rbxassetid://87881912126351",
	["chevrons-left-right"] = "rbxassetid://132331219761704",
	["chevrons-right"] = "rbxassetid://134353805354361",
	["chevrons-right-left"] = "rbxassetid://96783734429291",
	["chevrons-up"] = "rbxassetid://88461690106632",
	["chevrons-up-down"] = "rbxassetid://71880540200693",
	["circle-arrow-down"] = "rbxassetid://129076838165145",
	["circle-arrow-left"] = "rbxassetid://88796613571531",
	["circle-arrow-out-down-left"] = "rbxassetid://107231337431973",
	["circle-arrow-out-down-right"] = "rbxassetid://70490689174861",
	["circle-arrow-out-up-left"] = "rbxassetid://79479678307645",
	["circle-arrow-out-up-right"] = "rbxassetid://127093834620465",
	["circle-arrow-right"] = "rbxassetid://97664127355280",
	["circle-arrow-up"] = "rbxassetid://72634350793509",
	["circle-check"] = "rbxassetid://88244323237265",
	["circle-check-big"] = "rbxassetid://105847305799404",
	["circle-chevron-down"] = "rbxassetid://88531529614731",
	["circle-chevron-left"] = "rbxassetid://109806050128867",
	["circle-chevron-right"] = "rbxassetid://130159833971034",
	["circle-chevron-up"] = "rbxassetid://126990996679640",
	["circle-dashed"] = "rbxassetid://122032109800866",
	["circle-divide"] = "rbxassetid://136980096833105",
	["circle-dollar-sign"] = "rbxassetid://102720278203768",
	["circle-dot"] = "rbxassetid://122878673716704",
	["circle-dot-dashed"] = "rbxassetid://107222591318022",
	["circle-ellipsis"] = "rbxassetid://72989868902667",
	["circle-equal"] = "rbxassetid://83415595687523",
	["circle-fading-plus"] = "rbxassetid://97734885169321",
	["circle-gauge"] = "rbxassetid://79712667314679",
	["circle-help"] = "rbxassetid://132353516577418",
	["circle-minus"] = "rbxassetid://98163850412523",
	["circle-off"] = "rbxassetid://95467094528299",
	["circle-parking"] = "rbxassetid://117482323268433",
	["circle-parking-off"] = "rbxassetid://80459013698184",
	["circle-pause"] = "rbxassetid://88794740338426",
	["circle-percent"] = "rbxassetid://125429815212970",
	["circle-play"] = "rbxassetid://84481789029543",
	["circle-plus"] = "rbxassetid://117262167984222",
	["circle-power"] = "rbxassetid://127349877206105",
	["circle-slash"] = "rbxassetid://98431785453122",
	["circle-slash-2"] = "rbxassetid://79541029224240",
	["circle-stop"] = "rbxassetid://109423106908446",
	["circle-user"] = "rbxassetid://87167719100614",
	["circle-user-round"] = "rbxassetid://113831490904568",
	["circle-x"] = "rbxassetid://106305483906363",
	["circuit-board"] = "rbxassetid://124136951218642",
	["citrus"] = "rbxassetid://79624448772527",
	["clapperboard"] = "rbxassetid://132343838416956",
	["clipboard"] = "rbxassetid://105021692319787",
	["clipboard-check"] = "rbxassetid://90432969741774",
	["clipboard-copy"] = "rbxassetid://85387882337161",
	["clipboard-edit"] = "rbxassetid://131193135046966",
	["clipboard-list"] = "rbxassetid://129402512748462",
	["clipboard-minus"] = "rbxassetid://94779294031183",
	["clipboard-paste"] = "rbxassetid://79192963603923",
	["clipboard-pen"] = "rbxassetid://99195778697194",
	["clipboard-pen-line"] = "rbxassetid://103555830963651",
	["clipboard-plus"] = "rbxassetid://74352366953056",
	["clipboard-signature"] = "rbxassetid://120750772696869",
	["clipboard-type"] = "rbxassetid://132835545998943",
	["clipboard-x"] = "rbxassetid://132658738057667",
	["clock"] = "rbxassetid://136533241128438",
	["clock-1"] = "rbxassetid://71498600757409",
	["clock-10"] = "rbxassetid://123641121766955",
	["clock-11"] = "rbxassetid://85845500811663",
	["clock-12"] = "rbxassetid://133878455420257",
	["clock-2"] = "rbxassetid://102975079908275",
	["clock-3"] = "rbxassetid://119663119982527",
	["clock-4"] = "rbxassetid://108792000100666",
	["clock-5"] = "rbxassetid://97840714155038",
	["clock-6"] = "rbxassetid://102025123837297",
	["clock-7"] = "rbxassetid://110824271252901",
	["clock-8"] = "rbxassetid://123515589399454",
	["clock-9"] = "rbxassetid://126662391246112",
	["cloud"] = "rbxassetid://136524873450824",
	["cloud-cog"] = "rbxassetid://108438517119798",
	["cloud-download"] = "rbxassetid://78768373704516",
	["cloud-drizzle"] = "rbxassetid://80789072164434",
	["cloud-fog"] = "rbxassetid://110403642693501",
	["cloud-hail"] = "rbxassetid://95998880244047",
	["cloud-lightning"] = "rbxassetid://118391347029403",
	["cloud-moon"] = "rbxassetid://120156057895579",
	["cloud-moon-rain"] = "rbxassetid://101513348432910",
	["cloud-off"] = "rbxassetid://111796785870393",
	["cloud-rain"] = "rbxassetid://130177212410873",
	["cloud-rain-wind"] = "rbxassetid://87893934921731",
	["cloud-snow"] = "rbxassetid://104971371973617",
	["cloud-sun"] = "rbxassetid://140109651313859",
	["cloud-sun-rain"] = "rbxassetid://132138781511885",
	["cloud-upload"] = "rbxassetid://86452290950086",
	["cloudy"] = "rbxassetid://132267475821363",
	["clover"] = "rbxassetid://128291338532394",
	["club"] = "rbxassetid://83110975306436",
	["code"] = "rbxassetid://75851496262862",
	["code-2"] = "rbxassetid://79541605299928",
	["code-xml"] = "rbxassetid://106124864132557",
	["codepen"] = "rbxassetid://131077252082543",
	["codesandbox"] = "rbxassetid://139298967633423",
	["coffee"] = "rbxassetid://125329933348791",
	["cog"] = "rbxassetid://123222732420633",
	["coins"] = "rbxassetid://117341212186115",
	["columns"] = "rbxassetid://96838631255058",
	["columns-2"] = "rbxassetid://110924811097991",
	["columns-3"] = "rbxassetid://88214025452433",
	["columns-4"] = "rbxassetid://100379574150921",
	["combine"] = "rbxassetid://103133480717944",
	["command"] = "rbxassetid://90385430770591",
	["compass"] = "rbxassetid://73836660434977",
	["component"] = "rbxassetid://106556990975641",
	["computer"] = "rbxassetid://72888027377165",
	["concierge-bell"] = "rbxassetid://134373387272639",
	["cone"] = "rbxassetid://80255197365555",
	["construction"] = "rbxassetid://77845797691565",
	["contact"] = "rbxassetid://102372888309353",
	["contact-2"] = "rbxassetid://100454539997812",
	["contact-round"] = "rbxassetid://117599766367773",
	["container"] = "rbxassetid://135116917100753",
	["contrast"] = "rbxassetid://71154426791470",
	["cookie"] = "rbxassetid://96083862569395",
	["cooking-pot"] = "rbxassetid://100393801714299",
	["copy"] = "rbxassetid://116378866141355",
	["copy-check"] = "rbxassetid://92397569046734",
	["copy-minus"] = "rbxassetid://75815893695780",
	["copy-plus"] = "rbxassetid://138173295478363",
	["copy-slash"] = "rbxassetid://74395410823283",
	["copy-x"] = "rbxassetid://98741265066436",
	["copyleft"] = "rbxassetid://103019482632984",
	["copyright"] = "rbxassetid://82044483134605",
	["corner-down-left"] = "rbxassetid://105689000447775",
	["corner-down-right"] = "rbxassetid://82061714010896",
	["corner-left-down"] = "rbxassetid://133517193053100",
	["corner-left-up"] = "rbxassetid://78035789940893",
	["corner-right-down"] = "rbxassetid://135390474501786",
	["corner-right-up"] = "rbxassetid://122661540167291",
	["corner-up-left"] = "rbxassetid://72973602941956",
	["corner-up-right"] = "rbxassetid://108297458644964",
	["cpu"] = "rbxassetid://105237370909681",
	["creative-commons"] = "rbxassetid://111243376462256",
	["credit-card"] = "rbxassetid://124946887228472",
	["croissant"] = "rbxassetid://77683374738482",
	["crop"] = "rbxassetid://121481502611712",
	["cross"] = "rbxassetid://93673591064028",
	["crosshair"] = "rbxassetid://83752373575368",
	["crown"] = "rbxassetid://92253403464658",
	["cuboid"] = "rbxassetid://117329818290748",
	["cup-soda"] = "rbxassetid://132120247880161",
	["currency"] = "rbxassetid://96706001818192",
	["cylinder"] = "rbxassetid://99158693669056",
	["database"] = "rbxassetid://99154172590159",
	["diamond"] = "rbxassetid://136889727768904",
	["diamond-percent"] = "rbxassetid://138695404542126",
	["dice-1"] = "rbxassetid://133629376866649",
	["dice-2"] = "rbxassetid://137517882571271",
	["dice-3"] = "rbxassetid://128612626459042",
	["dice-4"] = "rbxassetid://73117400593570",
	["dice-5"] = "rbxassetid://107643287892749",
	["dice-6"] = "rbxassetid://112067139297943",
	["dices"] = "rbxassetid://116678154854810",
	["diff"] = "rbxassetid://122850860032588",
	["disc"] = "rbxassetid://77318106935130",
	["disc-2"] = "rbxassetid://135460247355994",
	["disc-3"] = "rbxassetid://118087373340436",
	["disc-album"] = "rbxassetid://101298984360789",
	["divide"] = "rbxassetid://134571770296218",
	["divide-circle"] = "rbxassetid://115849848955050",
	["divide-square"] = "rbxassetid://78617148972524",
	["dna"] = "rbxassetid://131581201333424",
	["dna-off"] = "rbxassetid://90101733367858",
	["dock"] = "rbxassetid://96133720652582",
	["dog"] = "rbxassetid://123749328846346",
	["dollar-sign"] = "rbxassetid://74567340201672",
	["donut"] = "rbxassetid://123909563150383",
	["door-closed"] = "rbxassetid://118483980594708",
	["door-open"] = "rbxassetid://124230332524625",
	["dot"] = "rbxassetid://105006331197983",
	["download"] = "rbxassetid://109698732019071",
	["download-cloud"] = "rbxassetid://122841052352556",
	["drafting-compass"] = "rbxassetid://110585086142082",
	["drama"] = "rbxassetid://138828515077300",
	["dribbble"] = "rbxassetid://112906380564504",
	["drill"] = "rbxassetid://113833078477512",
	["droplet"] = "rbxassetid://91586468475195",
	["droplets"] = "rbxassetid://117720354071548",
	["drum"] = "rbxassetid://121019656655547",
	["drumstick"] = "rbxassetid://106711459328737",
	["dumbbell"] = "rbxassetid://130873531670678",
	["ear"] = "rbxassetid://92631431780796",
	["ear-off"] = "rbxassetid://81480882487332",
	["earth"] = "rbxassetid://75025349205767",
	["earth-lock"] = "rbxassetid://103673515494330",
	["eclipse"] = "rbxassetid://113566298471092",
	["egg"] = "rbxassetid://103880404435578",
	["egg-fried"] = "rbxassetid://137654273789326",
	["egg-off"] = "rbxassetid://99146230558760",
	["ellipsis"] = "rbxassetid://95127553964880",
	["ellipsis-vertical"] = "rbxassetid://95771045694204",
	["equal"] = "rbxassetid://79273099065269",
	["eraser"] = "rbxassetid://71210100060694",
	["euro"] = "rbxassetid://139202392240827",
	["expand"] = "rbxassetid://107643532357936",
	["external-link"] = "rbxassetid://78664150174274",
	["eye"] = "rbxassetid://127234874352422",
	["eye-off"] = "rbxassetid://85207295981701",
	["facebook"] = "rbxassetid://98822363427090",
	["factory"] = "rbxassetid://79319339232812",
	["fan"] = "rbxassetid://76323281744636",
	["fast-forward"] = "rbxassetid://131011550754955",
	["feather"] = "rbxassetid://103991922506350",
	["fence"] = "rbxassetid://90935998613863",
	["ferris-wheel"] = "rbxassetid://94538249337586",
	["figma"] = "rbxassetid://103020132259719",
	["file"] = "rbxassetid://108499043987115",
	["file-archive"] = "rbxassetid://78133118745021",
	["file-audio"] = "rbxassetid://101306436065858",
	["file-audio-2"] = "rbxassetid://103353018363480",
	["file-axis-3d"] = "rbxassetid://136107008496948",
	["file-badge"] = "rbxassetid://135829024450190",
	["file-badge-2"] = "rbxassetid://87916835926622",
	["file-bar-chart"] = "rbxassetid://92900624303400",
	["file-bar-chart-2"] = "rbxassetid://133337118425916",
	["file-box"] = "rbxassetid://102441183584476",
	["file-check"] = "rbxassetid://91719007832323",
	["file-check-2"] = "rbxassetid://120611252466724",
	["file-clock"] = "rbxassetid://101240345040794",
	["file-code"] = "rbxassetid://93918366472395",
	["file-code-2"] = "rbxassetid://77999709917415",
	["file-cog"] = "rbxassetid://130835463141181",
	["file-diff"] = "rbxassetid://132890714271689",
	["file-digit"] = "rbxassetid://108016195781167",
	["file-down"] = "rbxassetid://79495546108963",
	["file-edit"] = "rbxassetid://82156880342025",
	["file-heart"] = "rbxassetid://138364329637312",
	["file-image"] = "rbxassetid://83675710276234",
	["file-input"] = "rbxassetid://78561929224193",
	["file-json"] = "rbxassetid://98868866618869",
	["file-json-2"] = "rbxassetid://92610524789574",
	["file-key"] = "rbxassetid://83249504215614",
	["file-key-2"] = "rbxassetid://103006369640378",
	["file-line-chart"] = "rbxassetid://84182680444173",
	["file-lock"] = "rbxassetid://140186307068344",
	["file-lock-2"] = "rbxassetid://126656887901996",
	["file-minus"] = "rbxassetid://138371877961417",
	["file-minus-2"] = "rbxassetid://107551117550330",
	["file-music"] = "rbxassetid://107180630571772",
	["file-output"] = "rbxassetid://109566424197143",
	["file-pen"] = "rbxassetid://134577965177665",
	["file-pen-line"] = "rbxassetid://90852962587361",
	["file-pie-chart"] = "rbxassetid://94554256943610",
	["file-plus"] = "rbxassetid://74194167957081",
	["file-plus-2"] = "rbxassetid://111571245681686",
	["file-question"] = "rbxassetid://128415338385227",
	["file-scan"] = "rbxassetid://132590981389921",
	["file-search"] = "rbxassetid://131130928074464",
	["file-search-2"] = "rbxassetid://139930116408040",
	["file-signature"] = "rbxassetid://87096324580559",
	["file-sliders"] = "rbxassetid://133181135528313",
	["file-spreadsheet"] = "rbxassetid://117808207510717",
	["file-stack"] = "rbxassetid://132187715148899",
	["file-symlink"] = "rbxassetid://122206323516270",
	["file-terminal"] = "rbxassetid://91847143440556",
	["file-text"] = "rbxassetid://92774566080911",
	["file-type"] = "rbxassetid://139551268989315",
	["file-type-2"] = "rbxassetid://91173675777316",
	["file-up"] = "rbxassetid://99191463679083",
	["file-video"] = "rbxassetid://105252283775469",
	["file-video-2"] = "rbxassetid://130213998083954",
	["file-volume"] = "rbxassetid://119603558694315",
	["file-volume-2"] = "rbxassetid://139949156797892",
	["file-warning"] = "rbxassetid://89824347717079",
	["file-x"] = "rbxassetid://117124390222574",
	["file-x-2"] = "rbxassetid://136449417648465",
	["files"] = "rbxassetid://78685849153126",
	["film"] = "rbxassetid://120941801045330",
	["filter"] = "rbxassetid://100930784445785",
	["filter-x"] = "rbxassetid://85838104400923",
	["fingerprint"] = "rbxassetid://109514257830136",
	["fire-extinguisher"] = "rbxassetid://84862159260845",
	["fish"] = "rbxassetid://114555142566431",
	["fish-off"] = "rbxassetid://99443044829026",
	["fish-symbol"] = "rbxassetid://123702927226939",
	["flag"] = "rbxassetid://121835250831612",
	["flag-off"] = "rbxassetid://90046025355940",
	["flag-triangle-left"] = "rbxassetid://73117581559482",
	["flag-triangle-right"] = "rbxassetid://106524126597496",
	["flame"] = "rbxassetid://125012650497883",
	["flame-kindling"] = "rbxassetid://136834319064926",
	["flashlight"] = "rbxassetid://110881718712443",
	["flashlight-off"] = "rbxassetid://117038550056668",
	["flask-conical"] = "rbxassetid://115528123394259",
	["flask-conical-off"] = "rbxassetid://102385597737770",
	["flask-round"] = "rbxassetid://118701306736141",
	["flip-horizontal"] = "rbxassetid://76347241876815",
	["flip-horizontal-2"] = "rbxassetid://107329750779249",
	["flip-vertical"] = "rbxassetid://121575310281690",
	["flip-vertical-2"] = "rbxassetid://77578710261033",
	["flower"] = "rbxassetid://98459040977090",
	["flower-2"] = "rbxassetid://79478214327919",
	["focus"] = "rbxassetid://116191961683883",
	["fold-horizontal"] = "rbxassetid://133102230855922",
	["fold-vertical"] = "rbxassetid://128556601978376",
	["folder"] = "rbxassetid://77937190465422",
	["folder-archive"] = "rbxassetid://96956679126324",
	["folder-check"] = "rbxassetid://95477621394824",
	["folder-clock"] = "rbxassetid://137926892639070",
	["folder-closed"] = "rbxassetid://86427718056887",
	["folder-cog"] = "rbxassetid://127866486547434",
	["folder-dot"] = "rbxassetid://129773010201383",
	["folder-down"] = "rbxassetid://82793534945672",
	["folder-edit"] = "rbxassetid://102495189191583",
	["folder-git"] = "rbxassetid://104507928948019",
	["folder-git-2"] = "rbxassetid://85014883332248",
	["folder-heart"] = "rbxassetid://110088173047332",
	["folder-input"] = "rbxassetid://132837435930621",
	["folder-kanban"] = "rbxassetid://138103158509024",
	["folder-key"] = "rbxassetid://130401922270021",
	["folder-lock"] = "rbxassetid://111493727654155",
	["folder-minus"] = "rbxassetid://97790081587083",
	["folder-open"] = "rbxassetid://112237915867403",
	["folder-open-dot"] = "rbxassetid://90332268376865",
	["folder-output"] = "rbxassetid://125946013402264",
	["folder-pen"] = "rbxassetid://81838874164795",
	["folder-plus"] = "rbxassetid://71462957431660",
	["folder-root"] = "rbxassetid://80403663819762",
	["folder-search"] = "rbxassetid://109602276944932",
	["folder-search-2"] = "rbxassetid://74614286288240",
	["folder-symlink"] = "rbxassetid://89907141903257",
	["folder-sync"] = "rbxassetid://137088423628527",
	["folder-tree"] = "rbxassetid://78199416535568",
	["folder-up"] = "rbxassetid://85416900334449",
	["folder-x"] = "rbxassetid://103887939759350",
	["folders"] = "rbxassetid://97828544806816",
	["footprints"] = "rbxassetid://80792036653047",
	["forklift"] = "rbxassetid://117529645336183",
	["form-input"] = "rbxassetid://73368443063193",
	["forward"] = "rbxassetid://78301309129142",
	["frame"] = "rbxassetid://81913255681858",
	["framer"] = "rbxassetid://117525065607897",
	["frown"] = "rbxassetid://88589722723911",
	["fuel"] = "rbxassetid://112915457104961",
	["fullscreen"] = "rbxassetid://92176335589571",
	["function-square"] = "rbxassetid://77009803117016",
	["gallery-horizontal"] = "rbxassetid://113964455804231",
	["gallery-horizontal-end"] = "rbxassetid://125589356860308",
	["gallery-thumbnails"] = "rbxassetid://123093292028306",
	["gallery-vertical"] = "rbxassetid://109130466006021",
	["gallery-vertical-end"] = "rbxassetid://122352399696695",
	["gamepad"] = "rbxassetid://81482768981191",
	["gamepad-2"] = "rbxassetid://99293705721130",
	["gantt-chart"] = "rbxassetid://122456724985241",
	["gantt-chart-square"] = "rbxassetid://73571197135748",
	["gauge"] = "rbxassetid://128279962545721",
	["gauge-circle"] = "rbxassetid://110231832967256",
	["gavel"] = "rbxassetid://118993398179839",
	["gem"] = "rbxassetid://125353572203968",
	["ghost"] = "rbxassetid://132705178126217",
	["gift"] = "rbxassetid://87706885156127",
	["git-branch"] = "rbxassetid://101518089376526",
	["git-branch-plus"] = "rbxassetid://127909649257701",
	["git-commit-horizontal"] = "rbxassetid://91306319670540",
	["git-commit-vertical"] = "rbxassetid://101185915909200",
	["git-compare"] = "rbxassetid://134611228556653",
	["git-compare-arrows"] = "rbxassetid://134203912676625",
	["git-fork"] = "rbxassetid://138214272765755",
	["git-graph"] = "rbxassetid://126789259203618",
	["git-merge"] = "rbxassetid://118868315103570",
	["git-pull-request"] = "rbxassetid://117991178843732",
	["git-pull-request-arrow"] = "rbxassetid://133155768650667",
	["git-pull-request-closed"] = "rbxassetid://74188383635944",
	["git-pull-request-create"] = "rbxassetid://108540858735398",
	["git-pull-request-create-arrow"] = "rbxassetid://75317536980451",
	["git-pull-request-draft"] = "rbxassetid://127220095778670",
	["github"] = "rbxassetid://140138081031269",
	["gitlab"] = "rbxassetid://109316577965403",
	["glass-water"] = "rbxassetid://125170765146614",
	["glasses"] = "rbxassetid://77027406085123",
	["globe"] = "rbxassetid://125685532120024",
	["globe-2"] = "rbxassetid://112945472486319",
	["globe-lock"] = "rbxassetid://96469366281710",
	["goal"] = "rbxassetid://90015442702200",
	["grab"] = "rbxassetid://117741873625250",
	["graduation-cap"] = "rbxassetid://140187510907091",
	["grape"] = "rbxassetid://73195418744413",
	["grid-2x2"] = "rbxassetid://134599229810680",
	["grid-3x3"] = "rbxassetid://108197747587523",
	["grip"] = "rbxassetid://88188569450143",
	["grip-horizontal"] = "rbxassetid://72027364608348",
	["grip-vertical"] = "rbxassetid://136050395759142",
	["group"] = "rbxassetid://79946652686375",
	["guitar"] = "rbxassetid://135654565391445",
	["ham"] = "rbxassetid://134057117057030",
	["hammer"] = "rbxassetid://73956316105509",
	["hand"] = "rbxassetid://83088528355903",
	["hand-coins"] = "rbxassetid://85922324710029",
	["hand-heart"] = "rbxassetid://124155721578457",
	["hand-helping"] = "rbxassetid://95094264299544",
	["hand-metal"] = "rbxassetid://105555696144202",
	["hand-platter"] = "rbxassetid://101356141176839",
	["handshake"] = "rbxassetid://121760224402586",
	["hard-drive"] = "rbxassetid://115211376876196",
	["hard-drive-download"] = "rbxassetid://115854711953657",
	["hard-drive-upload"] = "rbxassetid://112990104477043",
	["hard-hat"] = "rbxassetid://105207891316460",
	["hash"] = "rbxassetid://128945191245705",
	["haze"] = "rbxassetid://86624380139587",
	["hdmi-port"] = "rbxassetid://123935181216786",
	["heading"] = "rbxassetid://115666667306834",
	["heading-1"] = "rbxassetid://82056941503516",
	["heading-2"] = "rbxassetid://109194333144049",
	["heading-3"] = "rbxassetid://86456694536830",
	["heading-4"] = "rbxassetid://108808532352504",
	["heading-5"] = "rbxassetid://84468448396475",
	["heading-6"] = "rbxassetid://70885434512827",
	["headphones"] = "rbxassetid://89990513082092",
	["headset"] = "rbxassetid://77155289443816",
	["heart"] = "rbxassetid://88525382655929",
	["heart-crack"] = "rbxassetid://78532998725036",
	["heart-handshake"] = "rbxassetid://88807882205984",
	["heart-off"] = "rbxassetid://121500734414824",
	["heart-pulse"] = "rbxassetid://101116623654468",
	["heater"] = "rbxassetid://75867015789217",
	["help-circle"] = "rbxassetid://71693802872044",
	["helping-hand"] = "rbxassetid://82838882533396",
	["hexagon"] = "rbxassetid://111932983587355",
	["highlighter"] = "rbxassetid://124195908160173",
	["history"] = "rbxassetid://70375455140492",
	["home"] = "rbxassetid://109841253338329",
	["hop"] = "rbxassetid://87886892027508",
	["hop-off"] = "rbxassetid://124047203843704",
	["hospital"] = "rbxassetid://100542468114469",
	["hotel"] = "rbxassetid://88463240253197",
	["hourglass"] = "rbxassetid://135654740495171",
	["ice-cream"] = "rbxassetid://95314536020685",
	["ice-cream-2"] = "rbxassetid://93935347717656",
	["ice-cream-bowl"] = "rbxassetid://116507918255217",
	["ice-cream-cone"] = "rbxassetid://72823870951577",
	["image"] = "rbxassetid://114022611279795",
	["image-down"] = "rbxassetid://91697762317652",
	["image-minus"] = "rbxassetid://111691180013117",
	["image-off"] = "rbxassetid://113890586559666",
	["image-plus"] = "rbxassetid://131640557457656",
	["image-up"] = "rbxassetid://95362531246536",
	["images"] = "rbxassetid://87539822715105",
	["import"] = "rbxassetid://87776530532335",
	["inbox"] = "rbxassetid://131993988107472",
	["indent"] = "rbxassetid://111431763044113",
	["indent-decrease"] = "rbxassetid://77902371540680",
	["indent-increase"] = "rbxassetid://116043459584133",
	["indian-rupee"] = "rbxassetid://121515804799242",
	["infinity"] = "rbxassetid://77975814002740",
	["info"] = "rbxassetid://120620848266512",
	["inspection-panel"] = "rbxassetid://93487140703578",
	["instagram"] = "rbxassetid://88504800931130",
	["italic"] = "rbxassetid://96844815325902",
	["iteration-ccw"] = "rbxassetid://114475186061127",
	["iteration-cw"] = "rbxassetid://130833288197698",
	["japanese-yen"] = "rbxassetid://108845518454015",
	["joystick"] = "rbxassetid://75024649968329",
	["kanban"] = "rbxassetid://132557744047883",
	["kanban-square"] = "rbxassetid://124564901729634",
	["kanban-square-dashed"] = "rbxassetid://134205902924289",
	["key"] = "rbxassetid://83474888140571",
	["key-round"] = "rbxassetid://116918931002434",
	["key-square"] = "rbxassetid://79693131186843",
	["keyboard"] = "rbxassetid://121978468376124",
	["keyboard-music"] = "rbxassetid://74763240290099",
	["lamp"] = "rbxassetid://123765123149989",
	["lamp-ceiling"] = "rbxassetid://120174084956571",
	["lamp-desk"] = "rbxassetid://125995036157694",
	["lamp-floor"] = "rbxassetid://102217348025530",
	["lamp-wall-down"] = "rbxassetid://134067530649420",
	["lamp-wall-up"] = "rbxassetid://101034120941267",
	["land-plot"] = "rbxassetid://114974071140535",
	["landmark"] = "rbxassetid://130189940998950",
	["languages"] = "rbxassetid://130065428637597",
	["laptop"] = "rbxassetid://103798905446648",
	["laptop-2"] = "rbxassetid://106021728338003",
	["laptop-minimal"] = "rbxassetid://91920768368168",
	["lasso"] = "rbxassetid://110262485516329",
	["lasso-select"] = "rbxassetid://112600066891219",
	["laugh"] = "rbxassetid://115974660887808",
	["layers"] = "rbxassetid://114499998778667",
	["layers-2"] = "rbxassetid://87219208863328",
	["layers-3"] = "rbxassetid://114549653986465",
	["layout"] = "rbxassetid://75056433029964",
	["layout-dashboard"] = "rbxassetid://70433574792490",
	["layout-grid"] = "rbxassetid://89644754139307",
	["layout-list"] = "rbxassetid://72384664085473",
	["layout-panel-left"] = "rbxassetid://117264898598467",
	["layout-panel-top"] = "rbxassetid://135570881026156",
	["layout-template"] = "rbxassetid://78078135578383",
	["leaf"] = "rbxassetid://70846801126940",
	["leafy-green"] = "rbxassetid://94770162749325",
	["library"] = "rbxassetid://114050057679028",
	["library-big"] = "rbxassetid://135791941822287",
	["library-square"] = "rbxassetid://132158761398954",
	["life-buoy"] = "rbxassetid://99147024142900",
	["ligature"] = "rbxassetid://75804099923602",
	["lightbulb"] = "rbxassetid://98419938500979",
	["lightbulb-off"] = "rbxassetid://126746194476977",
	["line-chart"] = "rbxassetid://115214641333880",
	["link"] = "rbxassetid://86131768436965",
	["link-2"] = "rbxassetid://107339085791087",
	["link-2-off"] = "rbxassetid://74994782779018",
	["linkedin"] = "rbxassetid://102928864661994",
	["list"] = "rbxassetid://101699539545687",
	["list-checks"] = "rbxassetid://133109875194066",
	["list-collapse"] = "rbxassetid://103651151660786",
	["list-end"] = "rbxassetid://116487672075047",
	["list-filter"] = "rbxassetid://83186010624431",
	["list-minus"] = "rbxassetid://119184210915074",
	["list-music"] = "rbxassetid://88988800995482",
	["list-ordered"] = "rbxassetid://100068475590931",
	["list-plus"] = "rbxassetid://124010335412192",
	["list-restart"] = "rbxassetid://91193864293753",
	["list-start"] = "rbxassetid://131366235513143",
	["list-todo"] = "rbxassetid://83287488939815",
	["list-tree"] = "rbxassetid://127759805921507",
	["list-video"] = "rbxassetid://117978552190904",
	["list-x"] = "rbxassetid://115746075160943",
	["loader"] = "rbxassetid://132295854994374",
	["loader-2"] = "rbxassetid://128780061297692",
	["loader-circle"] = "rbxassetid://71250150569964",
	["locate"] = "rbxassetid://106821189831430",
	["locate-fixed"] = "rbxassetid://80648116191645",
	["locate-off"] = "rbxassetid://121088730454886",
	["lock"] = "rbxassetid://119765975153029",
	["lock-keyhole"] = "rbxassetid://135504457058301",
	["lock-keyhole-open"] = "rbxassetid://132192657766903",
	["lock-open"] = "rbxassetid://71186154315213",
	["log-in"] = "rbxassetid://82241120685313",
	["log-out"] = "rbxassetid://140299936053191",
	["lollipop"] = "rbxassetid://102239398934579",
	["luggage"] = "rbxassetid://140614046877100",
	["m-square"] = "rbxassetid://97856747717836",
	["magnet"] = "rbxassetid://97474941633274",
	["mail"] = "rbxassetid://77537514051485",
	["mail-check"] = "rbxassetid://90824179551389",
	["mail-minus"] = "rbxassetid://104189493909738",
	["mail-open"] = "rbxassetid://74874447671108",
	["mail-plus"] = "rbxassetid://130540869833539",
	["mail-question"] = "rbxassetid://128924135790205",
	["mail-search"] = "rbxassetid://108269769085404",
	["mail-warning"] = "rbxassetid://126275145590627",
	["mail-x"] = "rbxassetid://97229750262408",
	["mailbox"] = "rbxassetid://104064071799815",
	["mails"] = "rbxassetid://120925930542398",
	["map"] = "rbxassetid://131325044235094",
	["map-pin"] = "rbxassetid://137091405832737",
	["map-pin-off"] = "rbxassetid://130126969919710",
	["map-pinned"] = "rbxassetid://78894827751778",
	["martini"] = "rbxassetid://108853683970464",
	["maximize"] = "rbxassetid://116546384863431",
	["maximize-2"] = "rbxassetid://130049637400171",
	["medal"] = "rbxassetid://97534791863003",
	["megaphone"] = "rbxassetid://139746713205639",
	["megaphone-off"] = "rbxassetid://130364738220291",
	["meh"] = "rbxassetid://117127044934876",
	["memory-stick"] = "rbxassetid://82464660673318",
	["menu"] = "rbxassetid://83047518441184",
	["menu-square"] = "rbxassetid://84168857053009",
	["merge"] = "rbxassetid://96640473379848",
	["message-circle"] = "rbxassetid://74163263000218",
	["message-circle-code"] = "rbxassetid://124462142601421",
	["message-circle-dashed"] = "rbxassetid://78559601215727",
	["message-circle-heart"] = "rbxassetid://122100978068245",
	["message-circle-more"] = "rbxassetid://72969556529414",
	["message-circle-off"] = "rbxassetid://106640802525475",
	["message-circle-plus"] = "rbxassetid://97202853233666",
	["message-circle-question"] = "rbxassetid://85003442346058",
	["message-circle-reply"] = "rbxassetid://96024981688039",
	["message-circle-warning"] = "rbxassetid://112239075926369",
	["message-circle-x"] = "rbxassetid://104081317224904",
	["message-square"] = "rbxassetid://86432989388834",
	["message-square-code"] = "rbxassetid://139338315973052",
	["message-square-dashed"] = "rbxassetid://127422492651127",
	["message-square-diff"] = "rbxassetid://120745701209397",
	["message-square-dot"] = "rbxassetid://131246995114947",
	["message-square-heart"] = "rbxassetid://137436561363370",
	["message-square-more"] = "rbxassetid://76812000893936",
	["message-square-off"] = "rbxassetid://97376166485199",
	["message-square-plus"] = "rbxassetid://77957118386462",
	["message-square-quote"] = "rbxassetid://97203851012575",
	["message-square-reply"] = "rbxassetid://138540430807955",
	["message-square-share"] = "rbxassetid://94526690702300",
	["message-square-text"] = "rbxassetid://128095657789286",
	["message-square-warning"] = "rbxassetid://83694786088101",
	["message-square-x"] = "rbxassetid://83972010967159",
	["messages-square"] = "rbxassetid://112345482432498",
	["mic"] = "rbxassetid://125870172276779",
	["mic-2"] = "rbxassetid://79774423165436",
	["mic-off"] = "rbxassetid://84064988822624",
	["mic-vocal"] = "rbxassetid://116345765074785",
	["microscope"] = "rbxassetid://134078584568005",
	["microwave"] = "rbxassetid://109575331253451",
	["milestone"] = "rbxassetid://88614752388873",
	["milk"] = "rbxassetid://119818923307142",
	["milk-off"] = "rbxassetid://72925919409773",
	["minimize"] = "rbxassetid://95555494586098",
	["minimize-2"] = "rbxassetid://96294437144715",
	["minus"] = "rbxassetid://95070996149109",
	["minus-circle"] = "rbxassetid://103303552772654",
	["minus-square"] = "rbxassetid://96983863580751",
	["monitor"] = "rbxassetid://70520152532392",
	["monitor-check"] = "rbxassetid://112341875921743",
	["monitor-dot"] = "rbxassetid://132673547251589",
	["monitor-down"] = "rbxassetid://132502390896673",
	["monitor-off"] = "rbxassetid://95048101284680",
	["monitor-pause"] = "rbxassetid://99458637542686",
	["monitor-play"] = "rbxassetid://107640137618506",
	["monitor-smartphone"] = "rbxassetid://81757216234228",
	["monitor-speaker"] = "rbxassetid://131099454095944",
	["monitor-stop"] = "rbxassetid://99235976282671",
	["monitor-up"] = "rbxassetid://116018518624879",
	["monitor-x"] = "rbxassetid://102604336229610",
	["moon"] = "rbxassetid://98353636264918",
	["moon-star"] = "rbxassetid://137086737657962",
	["more-horizontal"] = "rbxassetid://101330725759187",
	["more-vertical"] = "rbxassetid://76302166494262",
	["mountain"] = "rbxassetid://90592200130155",
	["mountain-snow"] = "rbxassetid://111710418991773",
	["mouse"] = "rbxassetid://122014945028597",
	["mouse-pointer"] = "rbxassetid://113428527051320",
	["mouse-pointer-2"] = "rbxassetid://84070353881242",
	["mouse-pointer-click"] = "rbxassetid://81854854241463",
	["mouse-pointer-square"] = "rbxassetid://112337311970951",
	["mouse-pointer-square-dashed"] = "rbxassetid://80677641664079",
	["move"] = "rbxassetid://77028714324861",
	["move-3d"] = "rbxassetid://82487420092874",
	["move-diagonal"] = "rbxassetid://111179404262244",
	["move-diagonal-2"] = "rbxassetid://128492050787735",
	["move-down"] = "rbxassetid://85099736811132",
	["move-down-left"] = "rbxassetid://138054515129112",
	["move-down-right"] = "rbxassetid://116621809745618",
	["move-horizontal"] = "rbxassetid://136107424781093",
	["move-left"] = "rbxassetid://89444723083105",
	["move-right"] = "rbxassetid://133586722586273",
	["move-up"] = "rbxassetid://76410952730524",
	["move-up-left"] = "rbxassetid://102293680652367",
	["move-up-right"] = "rbxassetid://88087592569369",
	["move-vertical"] = "rbxassetid://92087242547029",
	["music"] = "rbxassetid://132132095360900",
	["music-2"] = "rbxassetid://121112248614371",
	["music-3"] = "rbxassetid://75731760539974",
	["music-4"] = "rbxassetid://122935411241955",
	["navigation"] = "rbxassetid://76549947719521",
	["navigation-2"] = "rbxassetid://127270865325663",
	["navigation-2-off"] = "rbxassetid://74005663669130",
	["navigation-off"] = "rbxassetid://96787422854853",
	["network"] = "rbxassetid://110230147673946",
	["newspaper"] = "rbxassetid://115179113478597",
	["nfc"] = "rbxassetid://119131457808272",
	["notebook"] = "rbxassetid://93996170225525",
	["notebook-pen"] = "rbxassetid://70494109504383",
	["notebook-tabs"] = "rbxassetid://113749031276097",
	["notebook-text"] = "rbxassetid://86811328922423",
	["notepad-text"] = "rbxassetid://104957079697866",
	["notepad-text-dashed"] = "rbxassetid://113624610966525",
	["nut"] = "rbxassetid://77621843968987",
	["nut-off"] = "rbxassetid://84877157781266",
	["octagon"] = "rbxassetid://103646759535962",
	["octagon-alert"] = "rbxassetid://101226496664732",
	["octagon-pause"] = "rbxassetid://127095623629829",
	["octagon-x"] = "rbxassetid://103912968479362",
	["option"] = "rbxassetid://77581357923982",
	["orbit"] = "rbxassetid://79200159961573",
	["outdent"] = "rbxassetid://136657573552804",
	["package"] = "rbxassetid://106101842173393",
	["package-2"] = "rbxassetid://76736374924338",
	["package-check"] = "rbxassetid://100671298334773",
	["package-minus"] = "rbxassetid://72114807005321",
	["package-open"] = "rbxassetid://86470175749466",
	["package-plus"] = "rbxassetid://74357376952178",
	["package-search"] = "rbxassetid://108965513580143",
	["package-x"] = "rbxassetid://80178189812476",
	["paint-bucket"] = "rbxassetid://116536780343642",
	["paint-roller"] = "rbxassetid://76545833297923",
	["paintbrush"] = "rbxassetid://113234034461805",
	["paintbrush-2"] = "rbxassetid://116925836096427",
	["palette"] = "rbxassetid://127369887384101",
	["palmtree"] = "rbxassetid://85651135388680",
	["panel-bottom"] = "rbxassetid://86537618399617",
	["panel-bottom-close"] = "rbxassetid://91281796987492",
	["panel-bottom-dashed"] = "rbxassetid://130167117027190",
	["panel-bottom-inactive"] = "rbxassetid://97483023786802",
	["panel-bottom-open"] = "rbxassetid://86549932703136",
	["panel-left"] = "rbxassetid://125599129725759",
	["panel-left-close"] = "rbxassetid://106532774300164",
	["panel-left-dashed"] = "rbxassetid://115976249358122",
	["panel-left-inactive"] = "rbxassetid://102689057283340",
	["panel-left-open"] = "rbxassetid://126704485649345",
	["panel-right"] = "rbxassetid://83386566029978",
	["panel-right-close"] = "rbxassetid://133236216519470",
	["panel-right-dashed"] = "rbxassetid://138321632890167",
	["panel-right-inactive"] = "rbxassetid://95197732140314",
	["panel-right-open"] = "rbxassetid://107436518875633",
	["panel-top"] = "rbxassetid://80001561556081",
	["panel-top-close"] = "rbxassetid://124467779594157",
	["panel-top-dashed"] = "rbxassetid://79452019243803",
	["panel-top-inactive"] = "rbxassetid://135806161551683",
	["panel-top-open"] = "rbxassetid://88468571469051",
	["panels-left-bottom"] = "rbxassetid://100709335124708",
	["panels-right-bottom"] = "rbxassetid://118563843738058",
	["panels-top-left"] = "rbxassetid://119230493302275",
	["paperclip"] = "rbxassetid://101144735754292",
	["parentheses"] = "rbxassetid://117743859847736",
	["parking-circle"] = "rbxassetid://132958171449207",
	["parking-circle-off"] = "rbxassetid://90293787674695",
	["parking-meter"] = "rbxassetid://95540023655686",
	["parking-square"] = "rbxassetid://119709845027214",
	["parking-square-off"] = "rbxassetid://111516007201199",
	["party-popper"] = "rbxassetid://92886643958723",
	["pause"] = "rbxassetid://79610666871575",
	["pause-circle"] = "rbxassetid://121009275520669",
	["pause-octagon"] = "rbxassetid://75691149975017",
	["paw-print"] = "rbxassetid://97578437331341",
	["pc-case"] = "rbxassetid://134071343822649",
	["pen"] = "rbxassetid://101486948449510",
	["pen-line"] = "rbxassetid://108991407462745",
	["pen-square"] = "rbxassetid://124290018373176",
	["pen-tool"] = "rbxassetid://126917951709518",
	["pencil"] = "rbxassetid://113132794872298",
	["pencil-line"] = "rbxassetid://97622550721067",
	["pencil-ruler"] = "rbxassetid://83914055949508",
	["pentagon"] = "rbxassetid://133006808893408",
	["percent"] = "rbxassetid://138143948353522",
	["percent-circle"] = "rbxassetid://120133426400204",
	["percent-diamond"] = "rbxassetid://116484660741674",
	["percent-square"] = "rbxassetid://123104718284792",
	["person-standing"] = "rbxassetid://101118444346965",
	["phone"] = "rbxassetid://110402416146068",
	["phone-call"] = "rbxassetid://83844308787978",
	["phone-forwarded"] = "rbxassetid://121647613341736",
	["phone-incoming"] = "rbxassetid://80024725665109",
	["phone-missed"] = "rbxassetid://79555645036339",
	["phone-off"] = "rbxassetid://124218610436691",
	["phone-outgoing"] = "rbxassetid://107942094735434",
	["pi"] = "rbxassetid://94324814221349",
	["pi-square"] = "rbxassetid://104995627137456",
	["piano"] = "rbxassetid://119387553084830",
	["pickaxe"] = "rbxassetid://111300940329486",
	["picture-in-picture"] = "rbxassetid://131356651374909",
	["picture-in-picture-2"] = "rbxassetid://82685697007608",
	["pie-chart"] = "rbxassetid://102602815840153",
	["piggy-bank"] = "rbxassetid://137519559090410",
	["pilcrow"] = "rbxassetid://73426591830540",
	["pilcrow-square"] = "rbxassetid://104294263901485",
	["pill"] = "rbxassetid://102063979166015",
	["pin"] = "rbxassetid://84152083728286",
	["pin-off"] = "rbxassetid://79775551915820",
	["pipette"] = "rbxassetid://104047428948587",
	["pizza"] = "rbxassetid://137422469806542",
	["plane"] = "rbxassetid://123931033451986",
	["plane-landing"] = "rbxassetid://127564654216931",
	["plane-takeoff"] = "rbxassetid://71424495151201",
	["play"] = "rbxassetid://76386816441302",
	["play-circle"] = "rbxassetid://94679908148591",
	["play-square"] = "rbxassetid://88949301532557",
	["plug"] = "rbxassetid://92495517782055",
	["plug-2"] = "rbxassetid://90278231790155",
	["plug-zap"] = "rbxassetid://120081085677067",
	["plug-zap-2"] = "rbxassetid://114634662672913",
	["plus"] = "rbxassetid://101123124881873",
	["plus-circle"] = "rbxassetid://120968869021626",
	["plus-square"] = "rbxassetid://110356023190006",
	["pocket"] = "rbxassetid://84604104357709",
	["pocket-knife"] = "rbxassetid://75327579226876",
	["podcast"] = "rbxassetid://107827753005302",
	["pointer"] = "rbxassetid://98931495397575",
	["pointer-off"] = "rbxassetid://121208450103912",
	["popcorn"] = "rbxassetid://131831744800890",
	["popsicle"] = "rbxassetid://104185203372496",
	["pound-sterling"] = "rbxassetid://104324833143828",
	["power"] = "rbxassetid://89331085993646",
	["power-circle"] = "rbxassetid://116376776686511",
	["power-off"] = "rbxassetid://71082730746769",
	["power-square"] = "rbxassetid://119684962977179",
	["presentation"] = "rbxassetid://116401163910084",
	["printer"] = "rbxassetid://71465784501775",
	["projector"] = "rbxassetid://73231680903652",
	["proportions"] = "rbxassetid://78144579158638",
	["puzzle"] = "rbxassetid://117598556369229",
	["pyramid"] = "rbxassetid://132485249599747",
	["qr-code"] = "rbxassetid://113440393569209",
	["quote"] = "rbxassetid://131322529504476",
	["rabbit"] = "rbxassetid://114280087699339",
	["radar"] = "rbxassetid://132868138496209",
	["radiation"] = "rbxassetid://100877813176471",
	["radical"] = "rbxassetid://108409175619446",
	["radio"] = "rbxassetid://99420757373028",
	["radio-receiver"] = "rbxassetid://121282639721016",
	["radio-tower"] = "rbxassetid://88833838205757",
	["radius"] = "rbxassetid://74995747675698",
	["rail-symbol"] = "rbxassetid://97316226200213",
	["rainbow"] = "rbxassetid://103765621191575",
	["rat"] = "rbxassetid://87357329634876",
	["ratio"] = "rbxassetid://93282099315884",
	["receipt"] = "rbxassetid://92008292109070",
	["receipt-cent"] = "rbxassetid://112492211580771",
	["receipt-euro"] = "rbxassetid://133191175020669",
	["receipt-indian-rupee"] = "rbxassetid://133266746153788",
	["receipt-japanese-yen"] = "rbxassetid://124042872765776",
	["receipt-pound-sterling"] = "rbxassetid://100101322122623",
	["receipt-russian-ruble"] = "rbxassetid://121506664677675",
	["receipt-swiss-franc"] = "rbxassetid://99002246681862",
	["receipt-text"] = "rbxassetid://100006409297382",
	["rectangle-ellipsis"] = "rbxassetid://107119201863591",
	["rectangle-horizontal"] = "rbxassetid://138840515431449",
	["rectangle-vertical"] = "rbxassetid://105899574411289",
	["recycle"] = "rbxassetid://113939163175897",
	["redo"] = "rbxassetid://109330889951617",
	["redo-2"] = "rbxassetid://139377644547969",
	["redo-dot"] = "rbxassetid://103006780441917",
	["refresh-ccw"] = "rbxassetid://112330254035751",
	["refresh-ccw-dot"] = "rbxassetid://82338761134697",
	["refresh-cw"] = "rbxassetid://106497040962250",
	["refresh-cw-off"] = "rbxassetid://70915551154203",
	["refrigerator"] = "rbxassetid://112780018998815",
	["regex"] = "rbxassetid://134026857287988",
	["remove-formatting"] = "rbxassetid://138608399804923",
	["repeat"] = "rbxassetid://88751041821881",
	["repeat-1"] = "rbxassetid://83172378763568",
	["repeat-2"] = "rbxassetid://103267027937654",
	["replace"] = "rbxassetid://107047557421203",
	["replace-all"] = "rbxassetid://100838712445846",
	["reply"] = "rbxassetid://92729212112550",
	["reply-all"] = "rbxassetid://89383445888953",
	["rewind"] = "rbxassetid://112118266859844",
	["ribbon"] = "rbxassetid://138074895056157",
	["rocket"] = "rbxassetid://109537053598807",
	["rocking-chair"] = "rbxassetid://78801538856684",
	["roller-coaster"] = "rbxassetid://97027135474963",
	["rotate-3d"] = "rbxassetid://97818595741565",
	["rotate-ccw"] = "rbxassetid://75086444429266",
	["rotate-ccw-square"] = "rbxassetid://109860100695153",
	["rotate-cw"] = "rbxassetid://83145058297547",
	["rotate-cw-square"] = "rbxassetid://125618900116298",
	["route"] = "rbxassetid://92054788599928",
	["route-off"] = "rbxassetid://84281383994516",
	["router"] = "rbxassetid://137822323057124",
	["rows"] = "rbxassetid://137919453076186",
	["rows-2"] = "rbxassetid://95783038014917",
	["rows-3"] = "rbxassetid://120887473789104",
	["rows-4"] = "rbxassetid://116714271746099",
	["rss"] = "rbxassetid://133733106949535",
	["ruler"] = "rbxassetid://84633402845324",
	["russian-ruble"] = "rbxassetid://126835196314974",
	["sailboat"] = "rbxassetid://95990070790702",
	["salad"] = "rbxassetid://126822773594847",
	["sandwich"] = "rbxassetid://125331738014611",
	["satellite"] = "rbxassetid://76405829153460",
	["satellite-dish"] = "rbxassetid://80919601328215",
	["save"] = "rbxassetid://122894934359450",
	["save-all"] = "rbxassetid://130108174247404",
	["scale"] = "rbxassetid://104058148891720",
	["scale-3d"] = "rbxassetid://98514591753294",
	["scaling"] = "rbxassetid://101030566996452",
	["scan"] = "rbxassetid://125367266780285",
	["scan-barcode"] = "rbxassetid://97414347978098",
	["scan-eye"] = "rbxassetid://109514269737059",
	["scan-face"] = "rbxassetid://98379048258175",
	["scan-line"] = "rbxassetid://74491678843147",
	["scan-search"] = "rbxassetid://133304136560518",
	["scan-text"] = "rbxassetid://135056446730766",
	["scatter-chart"] = "rbxassetid://74267179296978",
	["school"] = "rbxassetid://127958337382355",
	["school-2"] = "rbxassetid://85807427737192",
	["scissors"] = "rbxassetid://105992192896067",
	["scissors-line-dashed"] = "rbxassetid://136613376152055",
	["scissors-square"] = "rbxassetid://74695197837525",
	["scissors-square-dashed-bottom"] = "rbxassetid://107920465612561",
	["screen-share"] = "rbxassetid://77511025094385",
	["screen-share-off"] = "rbxassetid://121685614490746",
	["scroll"] = "rbxassetid://120140373437385",
	["scroll-text"] = "rbxassetid://93551675076113",
	["search"] = "rbxassetid://72296609649861",
	["search-check"] = "rbxassetid://135876289053244",
	["search-code"] = "rbxassetid://96217854889522",
	["search-slash"] = "rbxassetid://103651057689299",
	["search-x"] = "rbxassetid://107116182495739",
	["send"] = "rbxassetid://94849431195865",
	["send-horizontal"] = "rbxassetid://71350661970492",
	["send-to-back"] = "rbxassetid://128357510439179",
	["separator-horizontal"] = "rbxassetid://138451510103519",
	["separator-vertical"] = "rbxassetid://136594330269338",
	["server"] = "rbxassetid://105706502741449",
	["server-cog"] = "rbxassetid://100022312079887",
	["server-crash"] = "rbxassetid://87758222542375",
	["server-off"] = "rbxassetid://80255747106695",
	["settings"] = "rbxassetid://106205298246017",
	["settings-2"] = "rbxassetid://109485777305919",
	["shapes"] = "rbxassetid://72318824907864",
	["share"] = "rbxassetid://78225483239202",
	["share-2"] = "rbxassetid://139712792470775",
	["sheet"] = "rbxassetid://74805372511449",
	["shell"] = "rbxassetid://103995324275618",
	["shield"] = "rbxassetid://106509993556171",
	["shield-alert"] = "rbxassetid://91754324662625",
	["shield-ban"] = "rbxassetid://124352578023288",
	["shield-check"] = "rbxassetid://71867984579031",
	["shield-ellipsis"] = "rbxassetid://93065391097116",
	["shield-half"] = "rbxassetid://123735656472960",
	["shield-minus"] = "rbxassetid://80388855203128",
	["shield-off"] = "rbxassetid://98525250043109",
	["shield-plus"] = "rbxassetid://121205118266112",
	["shield-question"] = "rbxassetid://114815120818758",
	["shield-x"] = "rbxassetid://75826463279777",
	["ship"] = "rbxassetid://98574156558498",
	["ship-wheel"] = "rbxassetid://130141263234416",
	["shirt"] = "rbxassetid://128162112866809",
	["shopping-bag"] = "rbxassetid://121389568871142",
	["shopping-basket"] = "rbxassetid://110161824939086",
	["shopping-cart"] = "rbxassetid://79435149356304",
	["shovel"] = "rbxassetid://96637119542790",
	["shower-head"] = "rbxassetid://114908638980660",
	["shrink"] = "rbxassetid://115135316516120",
	["shrub"] = "rbxassetid://79864992147519",
	["shuffle"] = "rbxassetid://103735725549548",
	["sigma"] = "rbxassetid://74383416855806",
	["sigma-square"] = "rbxassetid://132360260153111",
	["signal"] = "rbxassetid://126197135689656",
	["signal-high"] = "rbxassetid://93347669262895",
	["signal-low"] = "rbxassetid://84665611291998",
	["signal-medium"] = "rbxassetid://75062813653519",
	["signal-zero"] = "rbxassetid://109850227743382",
	["signpost"] = "rbxassetid://97962937781200",
	["signpost-big"] = "rbxassetid://87216549939239",
	["siren"] = "rbxassetid://81845882921662",
	["skip-back"] = "rbxassetid://137660494219613",
	["skip-forward"] = "rbxassetid://121822124041513",
	["skull"] = "rbxassetid://101060850237115",
	["slack"] = "rbxassetid://107723459729315",
	["slash"] = "rbxassetid://77878973734361",
	["slice"] = "rbxassetid://140518011325498",
	["sliders"] = "rbxassetid://105166722651208",
	["sliders-horizontal"] = "rbxassetid://125396339381135",
	["sliders-vertical"] = "rbxassetid://75780544616650",
	["smartphone"] = "rbxassetid://74962751233767",
	["smartphone-charging"] = "rbxassetid://86644420255103",
	["smartphone-nfc"] = "rbxassetid://121578015636822",
	["smile"] = "rbxassetid://129431925610335",
	["smile-plus"] = "rbxassetid://83315367165388",
	["snail"] = "rbxassetid://104438747965017",
	["snowflake"] = "rbxassetid://70879271596915",
	["sofa"] = "rbxassetid://87577807512220",
	["soup"] = "rbxassetid://123867447658880",
	["space"] = "rbxassetid://86056382889566",
	["spade"] = "rbxassetid://121221766194945",
	["sparkle"] = "rbxassetid://83114431765537",
	["sparkles"] = "rbxassetid://105634041692696",
	["speaker"] = "rbxassetid://117894179084666",
	["speech"] = "rbxassetid://86788645272110",
	["spell-check"] = "rbxassetid://139048235918692",
	["spell-check-2"] = "rbxassetid://77691901804556",
	["spline"] = "rbxassetid://127621289965723",
	["split"] = "rbxassetid://124184087776521",
	["split-square-horizontal"] = "rbxassetid://71187946462875",
	["split-square-vertical"] = "rbxassetid://77254227779817",
	["spray-can"] = "rbxassetid://97652569554326",
	["sprout"] = "rbxassetid://100976494216154",
	["square"] = "rbxassetid://135105418501265",
	["square-activity"] = "rbxassetid://123457120309378",
	["square-arrow-down"] = "rbxassetid://116832660638208",
	["square-arrow-down-left"] = "rbxassetid://90743878595626",
	["square-arrow-down-right"] = "rbxassetid://111115470362134",
	["square-arrow-left"] = "rbxassetid://118414350090559",
	["square-arrow-out-down-left"] = "rbxassetid://118423572451505",
	["square-arrow-out-down-right"] = "rbxassetid://82860326458804",
	["square-arrow-out-up-left"] = "rbxassetid://107517171610982",
	["square-arrow-out-up-right"] = "rbxassetid://96480170164917",
	["square-arrow-right"] = "rbxassetid://137471464720012",
	["square-arrow-up"] = "rbxassetid://130005030476582",
	["square-arrow-up-left"] = "rbxassetid://103366812234876",
	["square-arrow-up-right"] = "rbxassetid://80186154045078",
	["square-asterisk"] = "rbxassetid://85576779554554",
	["square-bottom-dashed-scissors"] = "rbxassetid://105977668655594",
	["square-check"] = "rbxassetid://122631573561562",
	["square-check-big"] = "rbxassetid://139404784607168",
	["square-chevron-down"] = "rbxassetid://120680078209607",
	["square-chevron-left"] = "rbxassetid://75397936728579",
	["square-chevron-right"] = "rbxassetid://76189118488226",
	["square-chevron-up"] = "rbxassetid://97181506287521",
	["square-code"] = "rbxassetid://76845656194464",
	["square-dashed-bottom"] = "rbxassetid://133040895929365",
	["square-dashed-bottom-code"] = "rbxassetid://103061363625640",
	["square-dashed-kanban"] = "rbxassetid://114545633956348",
	["square-dashed-mouse-pointer"] = "rbxassetid://123670726680392",
	["square-divide"] = "rbxassetid://107353979642451",
	["square-dot"] = "rbxassetid://110899495515389",
	["square-equal"] = "rbxassetid://124042600382551",
	["square-function"] = "rbxassetid://83985860709793",
	["square-gantt-chart"] = "rbxassetid://107284369076219",
	["square-kanban"] = "rbxassetid://97476877950543",
	["square-library"] = "rbxassetid://81887890003221",
	["square-m"] = "rbxassetid://135912337332436",
	["square-menu"] = "rbxassetid://135438142591878",
	["square-minus"] = "rbxassetid://78721357781624",
	["square-mouse-pointer"] = "rbxassetid://127552100194692",
	["square-parking"] = "rbxassetid://91463654971693",
	["square-parking-off"] = "rbxassetid://111927816549509",
	["square-pen"] = "rbxassetid://71257379947442",
	["square-percent"] = "rbxassetid://113289006657504",
	["square-pi"] = "rbxassetid://132511605174622",
	["square-pilcrow"] = "rbxassetid://87094629814766",
	["square-play"] = "rbxassetid://138697695062525",
	["square-plus"] = "rbxassetid://91942389112860",
	["square-power"] = "rbxassetid://120703265040347",
	["square-radical"] = "rbxassetid://134223878880054",
	["square-scissors"] = "rbxassetid://78779074277571",
	["square-sigma"] = "rbxassetid://94523643558062",
	["square-slash"] = "rbxassetid://78987954134223",
	["square-split-horizontal"] = "rbxassetid://125857047694996",
	["square-split-vertical"] = "rbxassetid://126418050285776",
	["square-stack"] = "rbxassetid://94687061933604",
	["square-terminal"] = "rbxassetid://75828907654568",
	["square-user"] = "rbxassetid://140235161621168",
	["square-user-round"] = "rbxassetid://81288587564855",
	["square-x"] = "rbxassetid://76206131996728",
	["squircle"] = "rbxassetid://99439828273252",
	["squirrel"] = "rbxassetid://120668151944533",
	["stamp"] = "rbxassetid://85130810524517",
	["star"] = "rbxassetid://72669221096319",
	["star-half"] = "rbxassetid://80822269649856",
	["star-off"] = "rbxassetid://120003686620511",
	["step-back"] = "rbxassetid://120706787286328",
	["step-forward"] = "rbxassetid://91046009066136",
	["stethoscope"] = "rbxassetid://78571774060105",
	["sticker"] = "rbxassetid://139865196874378",
	["sticky-note"] = "rbxassetid://98432110278865",
	["stop-circle"] = "rbxassetid://97489143368359",
	["store"] = "rbxassetid://121962391563311",
	["stretch-horizontal"] = "rbxassetid://78770748920269",
	["stretch-vertical"] = "rbxassetid://85907320465911",
	["strikethrough"] = "rbxassetid://90568214674515",
	["subscript"] = "rbxassetid://82653949184992",
	["subtitles"] = "rbxassetid://134234590631375",
	["sun"] = "rbxassetid://139232691165198",
	["sun-dim"] = "rbxassetid://131075444152110",
	["sun-medium"] = "rbxassetid://112704797109150",
	["sun-moon"] = "rbxassetid://121221641564933",
	["sun-snow"] = "rbxassetid://83004210487318",
	["sunrise"] = "rbxassetid://116733420530374",
	["sunset"] = "rbxassetid://101740056345650",
	["superscript"] = "rbxassetid://93191189359166",
	["swatch-book"] = "rbxassetid://70990631477660",
	["swiss-franc"] = "rbxassetid://72116456510352",
	["switch-camera"] = "rbxassetid://124033626341331",
	["sword"] = "rbxassetid://121406454377051",
	["swords"] = "rbxassetid://99199363807265",
	["syringe"] = "rbxassetid://86444160764731",
	["table"] = "rbxassetid://100826532869925",
	["table-2"] = "rbxassetid://129391889722576",
	["table-cells-merge"] = "rbxassetid://118490713113220",
	["table-cells-split"] = "rbxassetid://113945031629733",
	["table-columns-split"] = "rbxassetid://79195518284331",
	["table-properties"] = "rbxassetid://135976623395143",
	["table-rows-split"] = "rbxassetid://126696533672175",
	["tablet"] = "rbxassetid://90619723471983",
	["tablet-smartphone"] = "rbxassetid://78186066591210",
	["tablets"] = "rbxassetid://88043022962639",
	["tag"] = "rbxassetid://75425807137911",
	["tags"] = "rbxassetid://103166221753217",
	["tally-1"] = "rbxassetid://90000711698807",
	["tally-2"] = "rbxassetid://99935651880614",
	["tally-3"] = "rbxassetid://98958831676946",
	["tally-4"] = "rbxassetid://128656473677471",
	["tally-5"] = "rbxassetid://101955254503648",
	["tangent"] = "rbxassetid://103123484115035",
	["target"] = "rbxassetid://121091323240554",
	["telescope"] = "rbxassetid://103588488639070",
	["tent"] = "rbxassetid://91768489962137",
	["tent-tree"] = "rbxassetid://85050403463582",
	["terminal"] = "rbxassetid://102379915564176",
	["terminal-square"] = "rbxassetid://89706340938367",
	["test-tube"] = "rbxassetid://139701481278358",
	["test-tube-2"] = "rbxassetid://118913572969135",
	["test-tube-diagonal"] = "rbxassetid://121621592892259",
	["test-tubes"] = "rbxassetid://117323642962952",
	["text"] = "rbxassetid://99369759989955",
	["text-cursor"] = "rbxassetid://103697482936876",
	["text-cursor-input"] = "rbxassetid://84912489891242",
	["text-quote"] = "rbxassetid://102573021965795",
	["text-search"] = "rbxassetid://114489224126711",
	["text-select"] = "rbxassetid://99310852917353",
	["theater"] = "rbxassetid://89919220874053",
	["thermometer"] = "rbxassetid://90545345642681",
	["thermometer-snowflake"] = "rbxassetid://138010690931368",
	["thermometer-sun"] = "rbxassetid://82795165216031",
	["thumbs-down"] = "rbxassetid://73778874448741",
	["thumbs-up"] = "rbxassetid://96046658888813",
	["ticket"] = "rbxassetid://126875062984266",
	["ticket-check"] = "rbxassetid://117888043623314",
	["ticket-minus"] = "rbxassetid://89176175166723",
	["ticket-percent"] = "rbxassetid://88410626824232",
	["ticket-plus"] = "rbxassetid://83968600419805",
	["ticket-slash"] = "rbxassetid://79392492298521",
	["ticket-x"] = "rbxassetid://86658718829072",
	["timer"] = "rbxassetid://120164083411828",
	["timer-off"] = "rbxassetid://116991705734594",
	["timer-reset"] = "rbxassetid://79948324123231",
	["toggle-left"] = "rbxassetid://105639191695402",
	["toggle-right"] = "rbxassetid://129483325318573",
	["tornado"] = "rbxassetid://93796857097422",
	["torus"] = "rbxassetid://78822043673501",
	["touchpad"] = "rbxassetid://112333029100357",
	["touchpad-off"] = "rbxassetid://86546394503986",
	["tower-control"] = "rbxassetid://128131047012652",
	["toy-brick"] = "rbxassetid://81793486260595",
	["tractor"] = "rbxassetid://87948191954230",
	["traffic-cone"] = "rbxassetid://87190332091101",
	["train-front"] = "rbxassetid://91480038985820",
	["train-front-tunnel"] = "rbxassetid://77194453402235",
	["train-track"] = "rbxassetid://105798879242186",
	["tram-front"] = "rbxassetid://80023103356955",
	["trash"] = "rbxassetid://94712995845562",
	["trash-2"] = "rbxassetid://126010725826757",
	["tree-deciduous"] = "rbxassetid://109951315210525",
	["tree-palm"] = "rbxassetid://111070569131758",
	["tree-pine"] = "rbxassetid://71580980892868",
	["trees"] = "rbxassetid://79707751200645",
	["trello"] = "rbxassetid://90438659765426",
	["trending-down"] = "rbxassetid://122658819043338",
	["trending-up"] = "rbxassetid://86000419326493",
	["triangle"] = "rbxassetid://134878256295114",
	["triangle-alert"] = "rbxassetid://91165848022002",
	["triangle-right"] = "rbxassetid://105796120965583",
	["trophy"] = "rbxassetid://113055182645565",
	["truck"] = "rbxassetid://125468675952181",
	["turtle"] = "rbxassetid://73899487161474",
	["tv"] = "rbxassetid://130308429701946",
	["tv-2"] = "rbxassetid://129500347007411",
	["twitch"] = "rbxassetid://90697389361633",
	["twitter"] = "rbxassetid://90424880717042",
	["type"] = "rbxassetid://70694319369829",
	["umbrella"] = "rbxassetid://108749598923776",
	["umbrella-off"] = "rbxassetid://111820268638089",
	["underline"] = "rbxassetid://127096081441525",
	["undo"] = "rbxassetid://111464695038355",
	["undo-2"] = "rbxassetid://87358323292564",
	["undo-dot"] = "rbxassetid://102793353935041",
	["unfold-horizontal"] = "rbxassetid://85781955020909",
	["unfold-vertical"] = "rbxassetid://122887666597646",
	["ungroup"] = "rbxassetid://76318446818069",
	["university"] = "rbxassetid://102146636224428",
	["unlink"] = "rbxassetid://102194562745333",
	["unlink-2"] = "rbxassetid://108239607794680",
	["unlock"] = "rbxassetid://110263656507369",
	["unlock-keyhole"] = "rbxassetid://126931549237422",
	["unplug"] = "rbxassetid://123150141199349",
	["upload"] = "rbxassetid://118488857289315",
	["upload-cloud"] = "rbxassetid://121807815408739",
	["usb"] = "rbxassetid://75949167692936",
	["user"] = "rbxassetid://114567720540659",
	["user-2"] = "rbxassetid://92481398073007",
	["user-check"] = "rbxassetid://75620511859505",
	["user-check-2"] = "rbxassetid://73224920504446",
	["user-circle"] = "rbxassetid://111917761312899",
	["user-circle-2"] = "rbxassetid://96888447186214",
	["user-cog"] = "rbxassetid://87518742987519",
	["user-cog-2"] = "rbxassetid://115462370853742",
	["user-minus"] = "rbxassetid://94865546608687",
	["user-minus-2"] = "rbxassetid://93808234717021",
	["user-plus"] = "rbxassetid://101184880550364",
	["user-plus-2"] = "rbxassetid://104764183758140",
	["user-round"] = "rbxassetid://119713822992150",
	["user-round-check"] = "rbxassetid://99288072031664",
	["user-round-cog"] = "rbxassetid://127120627937146",
	["user-round-minus"] = "rbxassetid://129866427748569",
	["user-round-plus"] = "rbxassetid://101991526004413",
	["user-round-search"] = "rbxassetid://114857943818454",
	["user-round-x"] = "rbxassetid://89227016198055",
	["user-search"] = "rbxassetid://110388873642450",
	["user-square"] = "rbxassetid://136305896243658",
	["user-square-2"] = "rbxassetid://71391894371551",
	["user-x"] = "rbxassetid://138436637971548",
	["user-x-2"] = "rbxassetid://96976557144947",
	["users"] = "rbxassetid://85332511060401",
	["users-2"] = "rbxassetid://138651149526372",
	["users-round"] = "rbxassetid://103880524805720",
	["utensils"] = "rbxassetid://122537080261787",
	["utensils-crossed"] = "rbxassetid://100229317932246",
	["utility-pole"] = "rbxassetid://137834357386674",
	["variable"] = "rbxassetid://73932604072578",
	["vault"] = "rbxassetid://107415856993701",
	["vegan"] = "rbxassetid://127691293819852",
	["venetian-mask"] = "rbxassetid://84202958608655",
	["vibrate"] = "rbxassetid://140427675871522",
	["vibrate-off"] = "rbxassetid://102494346080496",
	["video"] = "rbxassetid://99411215690870",
	["video-off"] = "rbxassetid://81634790888002",
	["videotape"] = "rbxassetid://92799250697204",
	["view"] = "rbxassetid://102821349715124",
	["voicemail"] = "rbxassetid://121299677348672",
	["volume"] = "rbxassetid://127607149758269",
	["volume-1"] = "rbxassetid://115207748957226",
	["volume-2"] = "rbxassetid://129861259578431",
	["volume-x"] = "rbxassetid://106700331106145",
	["vote"] = "rbxassetid://137637654521705",
	["wallet"] = "rbxassetid://132318555862654",
	["wallet-2"] = "rbxassetid://120839431200970",
	["wallet-cards"] = "rbxassetid://86866924072285",
	["wallet-minimal"] = "rbxassetid://77655892701714",
	["wallpaper"] = "rbxassetid://76631821212930",
	["wand"] = "rbxassetid://95424916372879",
	["wand-2"] = "rbxassetid://84750107238092",
	["wand-sparkles"] = "rbxassetid://115623066336607",
	["warehouse"] = "rbxassetid://126757874656976",
	["washing-machine"] = "rbxassetid://72331434583186",
	["watch"] = "rbxassetid://103181426780078",
	["waves"] = "rbxassetid://98840358372718",
	["waypoints"] = "rbxassetid://101997233404191",
	["webcam"] = "rbxassetid://90027890284611",
	["webhook"] = "rbxassetid://110638252405523",
	["webhook-off"] = "rbxassetid://71995352392407",
	["weight"] = "rbxassetid://79312026690586",
	["wheat"] = "rbxassetid://115823998996262",
	["wheat-off"] = "rbxassetid://110571881208127",
	["whole-word"] = "rbxassetid://110504483563993",
	["wifi"] = "rbxassetid://104941258142372",
	["wifi-off"] = "rbxassetid://120795495190257",
	["wind"] = "rbxassetid://86165302601843",
	["wine"] = "rbxassetid://101623153529226",
	["wine-off"] = "rbxassetid://131814228138093",
	["workflow"] = "rbxassetid://78971198932745",
	["worm"] = "rbxassetid://98855303743824",
	["wrap-text"] = "rbxassetid://70866394776130",
	["wrench"] = "rbxassetid://85345725497834",
	["x"] = "rbxassetid://116396312853810",
	["x-circle"] = "rbxassetid://111132030834422",
	["x-octagon"] = "rbxassetid://105062643930018",
	["x-square"] = "rbxassetid://115678228554812",
	["youtube"] = "rbxassetid://134880265650906",
	["zap"] = "rbxassetid://109718589733073",
	["zap-off"] = "rbxassetid://115642996489807",
	["zoom-in"] = "rbxassetid://135570550221809",
	["zoom-out"] = "rbxassetid://100181096350591",
}

-- Hub icon names -> Lucide names. Call sites keep their old names.
local ICON_ALIAS = {
	logo = "swords", sword = "swords", flame = "flame", sprout = "sprout",
	run = "footprints", eye = "eye", bolt = "zap", user = "user",
	sliders = "sliders-horizontal", gear = "settings", search = "search",
	close = "x", minimize = "minus", plus = "plus", chevron = "chevron-down",
	check = "check", terminal = "terminal", copy = "copy",
	refresh = "refresh-cw", trash = "trash-2", resize = "maximize-2",
	clock = "clock", key = "key", keyboard = "keyboard", palette = "palette",
	info = "info", warn = "alert-triangle", alert = "alert-triangle",
	target = "target", cursor = "mouse-pointer-2", pin = "map-pin",
	shield = "shield", lock = "lock", timer = "timer", gauge = "gauge",
	wind = "wind", skull = "skull", heart = "heart", activity = "activity",
	box = "box", layers = "layers", gamepad = "gamepad-2",
	volume = "volume-2", image = "image", code = "code", file = "file-text",
	save = "save", undo = "undo-2", maximize = "maximize-2",
	up = "arrow-up", down = "arrow-down", star = "star",
}

local Icons = {}

function Icons.asset(name)
	local key = ICON_ALIAS[name] or name
	return LIB_ICONS[key]
end

function Icons.draw(parent, name, size, color)
	local asset = Icons.asset(name)
	local holder = Instance.new("ImageLabel")
	holder.Name = "Icon_" .. tostring(name)
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Size = UDim2.fromOffset(size, size)
	holder.ZIndex = parent.ZIndex + 1
	holder.ScaleType = Enum.ScaleType.Fit
	holder.ImageColor3 = color
	-- One whole image per icon: keep both rects at zero or it crops.
	holder.ImageRectSize = Vector2.new(0, 0)
	holder.ImageRectOffset = Vector2.new(0, 0)
	holder.Image = asset or ""
	holder.Parent = parent
	if not asset then
		-- Unknown name: first letter, so a missing icon never breaks the UI.
		local letter = Instance.new("TextLabel")
		letter.Name = "IconLetter"
		letter.BackgroundTransparency = 1
		letter.BorderSizePixel = 0
		letter.Size = UDim2.fromScale(1, 1)
		letter.Text = string.upper(string.sub(tostring(name), 1, 1))
		letter.TextColor3 = color
		letter.TextSize = math.max(9, size * 0.7)
		letter.Font = Theme.FontBold
		letter.ZIndex = holder.ZIndex
		letter.Parent = holder
	end
	return holder
end

local Util = {}

-- A bad property must never stop the build. It is skipped and reported.
Util.PropertyErrors = {}
Util.PropertyErrorLimit = 60
Util._warned = {}

function Util.recordPropertyError(inst, key, value, err)
	local className = "Instance"
	pcall(function()
		className = tostring(inst.ClassName)
	end)
	local fullName = "?"
	pcall(function()
		fullName = tostring(inst:GetFullName())
	end)
	local reason = tostring(err)
	reason = string.gsub(reason, '%s*"[^"]*"', "")
	if #Util.PropertyErrors < Util.PropertyErrorLimit then
		table.insert(Util.PropertyErrors, {
			class = className,
			property = tostring(key),
			instance = fullName,
			value = tostring(value),
			reason = reason,
		})
	end
	local tag = className .. "." .. tostring(key)
	if not Util._warned[tag] then
		Util._warned[tag] = true
		warn("[FightSchoolUI] Property error: " .. tostring(key) .. " on " .. className
			.. " " .. fullName .. " (" .. reason .. ") value=" .. tostring(value))
	end
end

function Util.setProps(inst, props)
	if type(props) ~= "table" then
		return inst
	end
	for key, value in pairs(props) do
		if key ~= "Parent" then
			local ok, err = pcall(function()
				inst[key] = value
			end)
			if not ok then
				Util.recordPropertyError(inst, key, value, err)
			end
		end
	end
	return inst
end

function Util.propertyErrorText()
	local lines = {}
	for _, entry in ipairs(Util.PropertyErrors) do
		table.insert(lines, "Property error: " .. entry.property .. " on " .. entry.class
			.. " " .. entry.instance .. " (" .. entry.reason .. ")")
	end
	if #lines == 0 then
		return "No property errors."
	end
	return table.concat(lines, "\n")
end

function Util.new(class, props, parent)
	local inst = Instance.new(class)
	Util.setProps(inst, props)
	if parent then
		inst.Parent = parent
	end
	return inst
end

function Util.corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

function Util.stroke(parent, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.White
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0.9
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function Util.padding(parent, x, y)
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, x)
	p.PaddingRight = UDim.new(0, x)
	p.PaddingTop = UDim.new(0, y)
	p.PaddingBottom = UDim.new(0, y)
	p.Parent = parent
	return p
end

function Util.clamp(value, lo, hi)
	if value < lo then
		return lo
	elseif value > hi then
		return hi
	end
	return value
end

function Util.round(value)
	return math.floor(value + 0.5)
end

function Util.lerp(a, b, t)
	return a + (b - a) * t
end

function Util.measure(text, size, bold)
	text = tostring(text == nil and "" or text)
	local ok, result = pcall(function()
		return TextService:GetTextSize(text, size, bold and Theme.FontBold or Theme.Font, Vector2.new(4096, 4096))
	end)
	if ok and type(result) == "table" and type(result.X) == "number" then
		return result.X
	end
	return #text * size * 0.55
end

function Util.tween(obj, props, time, style, direction)
	if not obj then
		return
	end
	local ok = pcall(function()
		local info = TweenInfo.new(time or 0.18, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
		local tween = TweenService:Create(obj, info, props)
		tween:Play()
	end)
	if not ok then
		for key, value in pairs(props) do
			pcall(function()
				obj[key] = value
			end)
		end
	end
end

function Util.mousePosition(input)
	if input and input.Position then
		return Vector2.new(input.Position.X, input.Position.Y)
	end
	local ok, pos = pcall(function()
		return UIS:GetMouseLocation()
	end)
	if ok and type(pos) == "table" then
		return Vector2.new(pos.X, pos.Y)
	end
	return Vector2.new(0, 0)
end

function Util.inRect(rect, x, y)
	return rect and x >= rect.x and x <= rect.x + rect.w and y >= rect.y and y <= rect.y + rect.h
end

function Util.hex(color)
	return string.format("#%02X%02X%02X", Util.round(color.R * 255), Util.round(color.G * 255), Util.round(color.B * 255))
end

function Util.hsv(h, s, v)
	h = (h % 1) * 6
	local i = math.floor(h)
	local f = h - i
	local p = v * (1 - s)
	local q = v * (1 - s * f)
	local t = v * (1 - s * (1 - f))
	local r, g, b
	if i == 0 then
		r, g, b = v, t, p
	elseif i == 1 then
		r, g, b = q, v, p
	elseif i == 2 then
		r, g, b = p, v, t
	elseif i == 3 then
		r, g, b = p, q, v
	elseif i == 4 then
		r, g, b = t, p, v
	else
		r, g, b = v, p, q
	end
	return Color3.fromRGB(Util.round(r * 255), Util.round(g * 255), Util.round(b * 255))
end

function Util.toHSV(color)
	local r, g, b = color.R, color.G, color.B
	local max = math.max(r, g, b)
	local min = math.min(r, g, b)
	local d = max - min
	local h, s = 0, 0
	if max > 0 then
		s = d / max
	end
	if d > 0 then
		if max == r then
			h = ((g - b) / d) % 6
		elseif max == g then
			h = (b - r) / d + 2
		else
			h = (r - g) / d + 4
		end
		h = h / 6
	end
	return h, s, max
end

function Util.ripple(parent, color)
	local size = 0
	pcall(function()
		size = parent.AbsoluteSize.X
	end)
	if size <= 0 then
		size = 120
	end
	local dot = Instance.new("Frame")
	dot.Name = "Ripple"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(4, 4)
	dot.BackgroundColor3 = color or Theme.Accent
	dot.BackgroundTransparency = 0.55
	dot.BorderSizePixel = 0
	dot.ZIndex = parent.ZIndex + 4
	dot.Parent = parent
	Util.corner(dot, 999)
	Util.tween(dot, { Size = UDim2.fromOffset(size * 2.2, size * 2.2), BackgroundTransparency = 1 }, 0.45)
	task.delay(0.5, function()
		if dot and dot.Parent then
			dot:Destroy()
		end
	end)
end

function Util.setter(el, fn)
	return function(a, b, c)
		if a == el then
			return fn(b, c)
		end
		return fn(a, b)
	end
end

function Util.copy(value)
	local kind = type(value)
	if typeof then
		local ok, name = pcall(typeof, value)
		if ok then
			kind = name
		end
	end
	if kind == "Color3" then
		return Color3.new(value.R, value.G, value.B)
	end
	if kind ~= "table" then
		return value
	end
	local copy = {}
	for key, item in pairs(value) do
		copy[key] = Util.copy(item)
	end
	return copy
end

function Icons.paint(holder, color)
	if not holder then
		return
	end
	pcall(function()
		if holder:IsA("ImageLabel") then
			holder.ImageColor3 = color
		elseif holder:IsA("TextLabel") then
			holder.TextColor3 = color
		end
	end)
	local ok, list = pcall(function()
		return holder:GetDescendants()
	end)
	if not ok or not list then
		return
	end
	for _, item in ipairs(list) do
		pcall(function()
			if item:IsA("ImageLabel") then
				item.ImageColor3 = color
			elseif item:IsA("TextLabel") then
				item.TextColor3 = color
			elseif item:IsA("Frame") then
				local transparency = item.BackgroundTransparency
				if transparency == nil then
					transparency = 0
				end
				if transparency < 1 then
					item.BackgroundColor3 = color
				end
				local stroke = item:FindFirstChildOfClass("UIStroke")
				if stroke then
					stroke.Color = color
				end
			end
		end)
	end
end

function Util.titleLabel(parent, props)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.RichText = false
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Font = Theme.Font
	label.TextColor3 = Theme.Text
	Util.setProps(label, props)
	label.Parent = parent
	return label
end
-- ==========================================================================
-- Layout numbers. Every block is measured in design pixels here, so the same
-- code draws the window at every screen size.
-- ==========================================================================

-- Every part is measured in layout units. A UIScale turns those units into
-- screen pixels. The phone layout is one design 378 units wide, so the scale
-- is close to 1 on a phone and its numbers read as screen pixels.
local DESKTOP_DIMS = {
	HEADER = 52, STATUS = 34, CHIPS = 58, PAD = 12, GAP = 12,
	ROW = 46, ROW_GAP = 6, CARD_GAP = 12, CARD_PAD = 12,
	BUTTON = 44, FEATURE = 44, LABEL = 20, SECTION = 26, DIVIDER = 14,
	CHIP = 44, TOP = 0, BOTTOM = 0, MARGIN = 8, HDR_BTN = 26,
}

-- Tight single column parts for a phone: short header, one chip row, a thin
-- status bar, 8 px under the notch and 12 px above the home bar.
local PHONE_DIMS = {
	HEADER = 46, STATUS = 24, CHIPS = 46, PAD = 10, GAP = 8,
	ROW = 40, ROW_GAP = 4, CARD_GAP = 8, CARD_PAD = 10,
	BUTTON = 36, FEATURE = 36, LABEL = 18, SECTION = 24, DIVIDER = 12,
	CHIP = 36, TOP = 8, BOTTOM = 12, MARGIN = 6, HDR_BTN = 36,
}

-- Phone held sideways: short header, a 132 wide sidebar in place of the chip
-- row, a 20 px status bar, 34 px rows, and 6 px at the top and the bottom.
-- SIDE is the safe edge kept free at the left and right, where the notch sits.
local LAND_DIMS = {
	HEADER = 40, STATUS = 20, CHIPS = 0, PAD = 10, GAP = 8,
	ROW = 34, ROW_GAP = 4, CARD_GAP = 8, CARD_PAD = 10,
	BUTTON = 32, FEATURE = 32, LABEL = 18, SECTION = 24, DIVIDER = 12,
	CHIP = 32, TOP = 6, BOTTOM = 6, MARGIN = 6, HDR_BTN = 32,
	SIDEBAR = 132, SIDE = 12, ICON = 18,
	SIDEBAR_ROW = 30, SIDEBAR_STRIDE = 32,
}

local Metrics = {
	HEADER = 52,
	STATUS = 34,
	SIDEBAR = 170,
	CHIPS = 58,
	PAD = 12,
	GAP = 12,
	DESKTOP_W = 700,
	DESKTOP_H = 460,
	MIN_W = 560,
	MIN_H = 380,
	MAX_W = 980,
	MAX_H = 660,
	PHONE_DESIGN_W = 378,
	LAND_DESIGN_H = 378,
	PHONE_MARGIN = 6,
	PHONE_MIN_SCALE = 0.34,
	MIN_CARD_W = 300,
	LAND_CARD_COLS_AT = 620,
	LAND_SIDE = 12,
	LAND_SIDE_MAX = 60,
	SIZE_MIN = 0.6,
	SIZE_MAX = 1.0,
	SIZE_STEP = 0.1,
	SIZE_FIT_MARGIN = 8,
}

function Metrics.normalizeMode(value)
	if value == "portrait" or value == "landscape" or value == "desktop" then
		return value
	end
	if value == true then
		return "portrait"
	end
	return "desktop"
end

function Metrics.dims(mode)
	mode = Metrics.normalizeMode(mode)
	local source = DESKTOP_DIMS
	if mode == "portrait" then
		source = PHONE_DIMS
	elseif mode == "landscape" then
		source = LAND_DIMS
	end
	local d = {}
	for key, value in pairs(source) do
		d[key] = value
	end
	-- Keep 8 px as the minimum top space in portrait, and grow it when the
	-- device reports a notch, so the header buttons never sit under it.
	if mode == "portrait" and Metrics.phoneTop and Metrics.phoneTop() > d.TOP then
		d.TOP = Metrics.phoneTop()
	end
	return d
end

function Metrics.phoneTop()
	local top = PHONE_DIMS.TOP
	pcall(function()
		local guiService = game:GetService("GuiService")
		local inset = guiService:GetGuiInset()
		if type(inset) == "table" and tonumber(inset.Y) and inset.Y > top then
			top = math.min(inset.Y, 60)
		end
	end)
	return top
end

function Metrics.sideInset()
	-- Sideways the notch is on a side edge. Keep that edge free so no button
	-- or label sits under it. 12 px is the minimum, grown from the inset when
	-- the device reports one, and never more than LAND_SIDE_MAX.
	local side = LAND_DIMS.SIDE
	pcall(function()
		local guiService = game:GetService("GuiService")
		local inset = guiService:GetGuiInset()
		if type(inset) == "table" and tonumber(inset.X) and inset.X > side then
			side = math.min(inset.X, Metrics.LAND_SIDE_MAX)
		end
	end)
	return side
end

function Metrics.configure(mode)
	mode = Metrics.normalizeMode(mode)
	local d = Metrics.dims(mode)
	for key, value in pairs(d) do
		Metrics[key] = value
	end
	Metrics.SIDEBAR = (mode == "landscape") and LAND_DIMS.SIDEBAR or 170
	Metrics._mode = mode
	Metrics._phoneDims = mode ~= "desktop"
end

function Metrics.rect(name, x, y, w, h)
	return { name = name, x = x, y = y, w = w, h = h }
end

function Metrics.viewport()
	if Metrics._vpOverride then
		return Metrics._vpOverride
	end
	local ok, vp = pcall(function()
		return workspace.CurrentCamera.ViewportSize
	end)
	if ok and type(vp) == "table" and vp.X > 0 and vp.Y > 0 then
		return Vector2.new(vp.X, vp.Y)
	end
	return Vector2.new(1280, 720)
end

function Metrics.touch()
	-- true: a touch device. false: no touch input. nil: the check failed.
	local ok, touch, keyboard = pcall(function()
		return UIS.TouchEnabled, UIS.KeyboardEnabled
	end)
	if not ok or type(touch) ~= "boolean" then
		return nil
	end
	if touch ~= true or keyboard == true then
		return false
	end
	return true
end

function Metrics.overrideMode()
	-- A wrong guess can be forced from Delta with one line:
	-- _G.FIAS_UI_MODE = "landscape"
	-- or by setting the FIAS_UI_MODE attribute on ReplicatedStorage.
	local value = nil
	pcall(function()
		local rs = game:GetService("ReplicatedStorage")
		if rs then
			value = rs:GetAttribute("FIAS_UI_MODE")
		end
	end)
	if type(value) ~= "string" then
		value = ENV and ENV.FIAS_UI_MODE
	end
	if type(value) ~= "string" then
		return nil
	end
	local lower = string.lower(value)
	if lower == "portrait" or lower == "landscape" or lower == "desktop" then
		return lower
	end
	return nil
end

function Metrics.mode(vp)
	vp = vp or Metrics.viewport()
	local forced = Metrics.overrideMode()
	if forced then
		return forced
	end
	-- A touch device is a phone. Decide by shape only, never by a size cap,
	-- because a high density screen can be more than 520 px tall sideways.
	local touch = Metrics.touch()
	if touch == true then
		local ratio = vp.X / math.max(vp.Y, 1)
		-- A nearly square screen counts as portrait.
		if ratio >= 0.95 and ratio <= 1.05 then
			return "portrait"
		end
		if vp.X > vp.Y then
			return "landscape"
		end
		return "portrait"
	end
	-- Narrow screenshot or window: portrait, as before.
	if vp.X < 600 then
		return "portrait"
	end
	-- No touch input, or the touch check failed: keep the old size rules.
	if vp.X > vp.Y and vp.Y < 520 then
		return "landscape"
	end
	if vp.X < 960 and vp.Y < 520 then
		return "landscape"
	end
	return "desktop"
end

function Metrics.isPhone(vp)
	return Metrics.mode(vp) ~= "desktop"
end

function Metrics.isLandscape(vp)
	return Metrics.mode(vp) == "landscape"
end

function Metrics.scaleFor(vp, mode, mul)
	mode = Metrics.normalizeMode(mode)
	if mode == "portrait" then
		-- Start from the screen width. The design is PHONE_DESIGN_W wide, so
		-- the window leaves PHONE_MARGIN at each side. The old 0.62 floor made
		-- a phone window wider than the screen, so the scale may now go down to
		-- PHONE_MIN_SCALE.
		local scale = (vp.X - Metrics.PHONE_MARGIN * 2) / Metrics.PHONE_DESIGN_W
		return Util.clamp(scale, Metrics.PHONE_MIN_SCALE, 1) * (mul or 1)
	elseif mode == "landscape" then
		-- Sideways the short side is the height, so the design is
		-- LAND_DESIGN_H tall and the scale keeps the same 6 px margin.
		local scale = (vp.Y - Metrics.PHONE_MARGIN * 2) / Metrics.LAND_DESIGN_H
		return Util.clamp(scale, Metrics.PHONE_MIN_SCALE, 1) * (mul or 1)
	end
	local scale = math.min(vp.X / 700, vp.Y / 460)
	return Util.clamp(scale, 0.62, 1.35) * (mul or 1)
end

function Metrics.geometry(dw, dh, vp, mul)
	local mode = Metrics.mode(vp)
	local phone = mode ~= "desktop"
	local scale = Metrics.scaleFor(vp, mode, mul)
	local d = Metrics.dims(mode)
	if phone then
		-- The window is the screen minus the margin, in both orientations.
		-- No fixed size cap and no desktop minimums.
		dw = math.max((vp.X - Metrics.PHONE_MARGIN * 2) / math.max(scale, 0.01), 200)
		dh = math.max((vp.Y - Metrics.PHONE_MARGIN * 2) / math.max(scale, 0.01), 200)
	else
		local fitW = vp.X / math.max(scale, 0.01)
		local fitH = vp.Y / math.max(scale, 0.01)
		dw = Util.clamp(fitW * 0.96, Metrics.MIN_W, Metrics.MAX_W)
		dh = Util.clamp(fitH * 0.95, Metrics.MIN_H, Metrics.MAX_H)
	end
	-- Sideways, keep the notch edge free inside the window.
	local side = (mode == "landscape") and Metrics.sideInset() or 0
	local innerW = math.max(dw - side * 2, 1)
	local blocks = {}
	blocks.header = Metrics.rect("Header", side, d.TOP, innerW, d.HEADER)
	if mode == "portrait" then
		local contentY = d.TOP + d.HEADER + d.CHIPS
		local contentH = dh - contentY - d.BOTTOM - d.STATUS
		blocks.chips = Metrics.rect("CategoryChips", 0, d.TOP + d.HEADER, dw, d.CHIPS)
		blocks.content = Metrics.rect("Content", 0, contentY, dw, math.max(contentH, 1))
	elseif mode == "landscape" then
		-- Sidebar under the header, full height. Content sits beside it.
		local bodyY = d.TOP + d.HEADER
		local bodyH = math.max(dh - bodyY - d.BOTTOM - d.STATUS, 1)
		blocks.sidebar = Metrics.rect("Sidebar", side, bodyY, d.SIDEBAR, bodyH)
		blocks.content = Metrics.rect("Content", side + d.SIDEBAR, bodyY, math.max(innerW - d.SIDEBAR, 120), bodyH)
	else
		blocks.sidebar = Metrics.rect("Sidebar", 0, d.HEADER, Metrics.SIDEBAR, dh - d.HEADER - d.STATUS)
		blocks.content = Metrics.rect("Content", Metrics.SIDEBAR, d.HEADER, math.max(dw - Metrics.SIDEBAR, 120), math.max(dh - d.HEADER - d.STATUS, 120))
	end
	blocks.status = Metrics.rect("StatusBar", side, dh - d.BOTTOM - d.STATUS, innerW, d.STATUS)
	return {
		phone = phone,
		mode = mode,
		side = side,
		dw = dw,
		dh = dh,
		scale = scale,
		dims = d,
		blocks = blocks,
	}
end

function Metrics.intersect(a, b)
	local x = math.max(a.x, b.x)
	local y = math.max(a.y, b.y)
	local x2 = math.min(a.x + a.w, b.x + b.w)
	local y2 = math.min(a.y + a.h, b.y + b.h)
	if x2 - x <= 0.5 or y2 - y <= 0.5 then
		return nil
	end
	return Metrics.rect(a.name .. "+" .. b.name, x, y, x2 - x, y2 - y)
end

local function rectLabel(rect)
	return string.format("%s (%d,%d %dx%d)", rect.name, Util.round(rect.x), Util.round(rect.y), Util.round(rect.w), Util.round(rect.h))
end

-- ==========================================================================
-- Window
-- ==========================================================================

local Window = {}
Window.__index = Window

function Window:_init(opts)
	opts = opts or {}
	self.Title = tostring(opts.Title or "FIAS HUB")
	self.Version = tostring(opts.Version or ("v" .. VERSION))
	self._unload = opts.Unload
	self._toggleKey = opts.Keybind or Enum.KeyCode.RightShift
	self._guiName = tostring(opts.GuiName or "FightSchoolUI")
	self._configFolder = tostring(opts.ConfigFolder or "FightSchoolUI")
	self._playerName = opts.PlayerName
	self._displayOrder = tonumber(opts.DisplayOrder) or 999

	self.flags = {}
	self._widgets = {}
	self._categories = {}
	self._categoryByName = {}
	self._conns = {}
	self._dead = false
	self._visible = true
	self._minimized = false
	self._consoleOpen = false
	self._search = ""
	self._logLines = {}
	self._toasts = {}
	self._searchPage = nil
	self._searchEntries = nil

	self._dw = Metrics.DESKTOP_W
	self._dh = Metrics.DESKTOP_H
	self._ox = 0
	self._oy = 0
	self._scale = 1
	self._phone = false
	self._scaleMul = 1
	self._blurEnabled = true
	self._fitFactor = 1
	self._shiftX = 0
	self._shiftY = 0
	self._fitOK = true
	self._needsModeLog = true

	-- Phone parts must be known before the cards and rows are built.
	self._vp = Metrics.viewport()
	self._mode = Metrics.mode(self._vp)
	self._phone = self._mode ~= "desktop"
	Metrics.configure(self._mode)
	-- 90% on a phone, 100% on a desktop, unless a size was set before.
	self._sizeMul = Util.clamp(tonumber(ENV.FIAS_UI_SCALE) or (self._phone and 0.9 or 1), Metrics.SIZE_MIN, Metrics.SIZE_MAX)

	self:_loadLayout()
	self:_buildGui()
	self:_createDefaultCategories()
	self:_selectCategory("Combat", true)
	self._needsModeLog = true
	self:_applyLayout()
	self:_bindLayoutSignals()
	self:_startLoops()
	self:_bindGlobalKeys()
end

function Window:_freshGui(name)
	local parent = nil
	local ok, hui = pcall(function()
		if gethui then
			return gethui()
		end
		return nil
	end)
	if ok and hui then
		parent = hui
	else
		local ok2, cg = pcall(function()
			return game:GetService("CoreGui")
		end)
		if ok2 and cg then
			parent = cg
		end
	end
	if not parent and LP then
		local ok3, pg = pcall(function()
			return LP:WaitForChild("PlayerGui")
		end)
		if ok3 then
			parent = pg
		end
	end
	if not parent then
		parent = game:GetService("Players")
	end

	local ok4, existing = pcall(function()
		return parent:FindFirstChild(name)
	end)
	if ok4 and existing then
		pcall(function()
			existing:Destroy()
		end)
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = self._displayOrder
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parent
	return gui
end

function Window:_buildGui()
	self.gui = self:_freshGui(self._guiName)
	self.root = Util.new("Frame", {
		Name = "Root",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 1,
	}, self.gui)

	-- Blur behind the game screen. One effect, removed on destroy.
	local okBlur, blur = pcall(function()
		for _, child in ipairs(Lighting:GetChildren()) do
			if child.Name == "FIAS_HUB_Blur" then
				child:Destroy()
			end
		end
		local b = Instance.new("BlurEffect")
		b.Name = "FIAS_HUB_Blur"
		b.Size = 14
		b.Parent = Lighting
		return b
	end)
	self.blur = okBlur and blur or nil

	self.shadow = Util.new("Frame", {
		Name = "DropShadow",
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(self._dw + 24, self._dh + 24),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 1,
	}, self.root)
	Util.corner(self.shadow, 18)

	self.win = Util.new("Frame", {
		Name = "Window",
		BackgroundColor3 = Theme.Base,
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(self._dw, self._dh),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 2,
	}, self.root)
	Util.corner(self.win, 12)
	Util.stroke(self.win, Theme.Line, 1, 0.9)

	self._scaleObj = Util.new("UIScale", {
		Scale = 1,
	}, self.win)

	self.header = Util.new("Frame", {
		Name = "Header",
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, Metrics.HEADER),
		ZIndex = 10,
	}, self.win)
	Util.corner(self.header, 12)
	self.headerLine = Util.new("Frame", {
		Name = "HeaderRule",
		BackgroundColor3 = Theme.Line,
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		ZIndex = 11,
	}, self.header)

	self:_buildHeader()
	self:_buildSidebar()
	self:_buildStatus()
	self:_buildConsole()
	self:_buildContent()
	self:_buildToasts()
end

function Window:_buildHeader()
	local logo = Util.new("Frame", {
		Name = "Logo",
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(14, 12),
		Size = UDim2.fromOffset(28, 28),
		ZIndex = 12,
	}, self.header)
	Util.corner(logo, 8)
	self.logo = logo
	local gradient = Util.new("UIGradient", {
		Color = ColorSequence.new(Theme.Accent, Theme.AccentDark),
		Rotation = 45,
	}, logo)
	self._logoGradient = gradient
	Icons.draw(logo, "logo", 16, Theme.White).Position = UDim2.fromOffset(6, 6)

	self.titleLabel = Util.titleLabel(self.header, {
		Name = "Title",
		Text = self.Title,
		Font = Theme.FontBold,
		TextSize = 15,
		Position = UDim2.fromOffset(50, 10),
		Size = UDim2.fromOffset(180, 18),
		ZIndex = 12,
	})
	self.versionLabel = Util.titleLabel(self.header, {
		Name = "Version",
		Text = self.Version,
		TextSize = 10,
		TextColor3 = Theme.Sub,
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 0.4,
		Position = UDim2.fromOffset(50 + Util.measure(self.Title, 15, true) + 8, 13),
		Size = UDim2.fromOffset(Util.measure(self.Version, 10) + 12, 15),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 12,
	})
	Util.corner(self.versionLabel, 4)

	-- Search box
	self.searchBox = Util.new("Frame", {
		Name = "SearchBox",
		BackgroundColor3 = Theme.Sunken,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(245, 10),
		Size = UDim2.fromOffset(210, 32),
		ZIndex = 12,
	}, self.header)
	Util.corner(self.searchBox, 8)
	Util.stroke(self.searchBox, Theme.Line, 1, 0.92)
	Icons.draw(self.searchBox, "search", 13, Theme.Muted).Position = UDim2.fromOffset(10, 9)
	self.searchInput = Util.new("TextBox", {
		Name = "SearchInput",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(30, 0),
		Size = UDim2.new(1, -38, 1, 0),
		Font = Theme.Font,
		TextSize = 12,
		TextColor3 = Theme.Text,
		PlaceholderText = "Search features...",
		PlaceholderColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		ClearTextOnFocus = false,
		ZIndex = 13,
	}, self.searchBox)
	self.searchInput:GetPropertyChangedSignal("Text"):Connect(function()
		if self._dead then
			return
		end
		self._search = tostring(self.searchInput.Text or "")
		self:_applySearch()
	end)

	self.minButton = self:_headerButton("Minimize", "minimize", 0)
	self.closeButton = self:_headerButton("Close", "close", 0)

	-- Ripple on the header buttons.
	for _, btn in ipairs({ self.minButton, self.closeButton }) do
		btn.MouseButton1Click:Connect(function()
			Util.ripple(btn, btn == self.closeButton and Theme.Error or Theme.White)
		end)
	end

	self.minButton.MouseButton1Click:Connect(function()
		if not self._dead then
			self:Minimize(not self._minimized)
		end
	end)
	self.closeButton.MouseButton1Click:Connect(function()
		if not self._dead then
			self:_confirmUnload()
		end
	end)

	self:_makeDraggable(self.header)
end

function Window:_headerButton(name, iconName, _unused)
	local btn = Util.new("TextButton", {
		Name = name,
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -48, 0, 13),
		Size = UDim2.fromOffset(26, 26),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 12,
	}, self.header)
	Util.corner(btn, 6)
	Icons.draw(btn, iconName, 14, Theme.Sub).Position = UDim2.fromOffset(6, 6)
	btn.MouseEnter:Connect(function()
		if self._dead then
			return
		end
		Util.tween(btn, { BackgroundTransparency = 0.85 }, 0.12)
	end)
	btn.MouseLeave:Connect(function()
		if self._dead then
			return
		end
		Util.tween(btn, { BackgroundTransparency = 1 }, 0.12)
	end)
	return btn
end

function Window:_buildSidebar()
	self.sidebar = Util.new("Frame", {
		Name = "Sidebar",
		BackgroundColor3 = Color3.fromRGB(22, 26, 33),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, Metrics.HEADER),
		Size = UDim2.new(0, Metrics.SIDEBAR, 0, self._dh - Metrics.HEADER - Metrics.STATUS),
		ZIndex = 6,
	}, self.win)
	-- The avatar sits in the sidebar user card only. Fixed offsets, no scale
	-- position, so it can never drift into the content area.
	self.avatar = Util.new("ImageLabel", {
		Name = "Avatar",
		AnchorPoint = Vector2.new(0, 0),
		BackgroundColor3 = Theme.Raised,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(14, 14),
		Size = UDim2.fromOffset(38, 38),
		Image = "",
		ZIndex = 7,
	}, self.sidebar)
	Util.corner(self.avatar, 19)
	Util.stroke(self.avatar, Theme.Accent, 1, 0.55)
	self.avatarLetter = Util.titleLabel(self.avatar, {
		Name = "AvatarLetter",
		Text = "?",
		Font = Theme.FontBold,
		TextSize = 16,
		TextColor3 = Theme.Text,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 8,
	})

	self.playerLabel = Util.titleLabel(self.sidebar, {
		Name = "PlayerName",
		Text = self._playerName or (LP and LP.DisplayName) or (LP and LP.Name) or "Player",
		Font = Theme.FontBold,
		TextSize = 12,
		Position = UDim2.fromOffset(60, 14),
		Size = UDim2.new(1, -74, 0, 16),
		ZIndex = 7,
	})
	self.playerSub = Util.titleLabel(self.sidebar, {
		Name = "PlayerSub",
		Text = "Fight In A School",
		TextSize = 10,
		TextColor3 = Theme.Muted,
		Position = UDim2.fromOffset(60, 31),
		Size = UDim2.new(1, -74, 0, 14),
		ZIndex = 7,
	})

	self.sidebarRule = Util.new("Frame", {
		Name = "SidebarRule",
		BackgroundColor3 = Theme.Line,
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 66),
		Size = UDim2.new(1, -24, 0, 1),
		ZIndex = 7,
	}, self.sidebar)

	self.categoryList = Util.new("ScrollingFrame", {
		Name = "CategoryList",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 76),
		Size = UDim2.new(1, 0, 1, -84),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Sub,
		ScrollBarImageTransparency = 0.6,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 7,
	}, self.sidebar)

	self.chipList = Util.new("ScrollingFrame", {
		Name = "CategoryChips",
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, Metrics.HEADER),
		Size = UDim2.new(1, 0, 0, Metrics.CHIPS),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ZIndex = 8,
	}, self.win)
	self.chipList.Visible = false

	self:_loadAvatar()
end

function Window:_loadAvatar()
	local letter = "?"
	local name = self._playerName or (LP and LP.DisplayName) or (LP and LP.Name) or "?"
	letter = string.upper(string.sub(name, 1, 1))
	if self.avatarLetter then
		self.avatarLetter.Text = letter
	end
	if not LP then
		return
	end
	local ok, image = pcall(function()
		return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
	end)
	if ok and type(image) == "string" and image ~= "" then
		self.avatar.Image = image
		self.avatarLetter.Visible = false
		local preloadOk = pcall(function()
			game:GetService("ContentProvider"):PreloadAsync({ self.avatar })
		end)
		if not preloadOk then
			self.avatar.Image = ""
			self.avatarLetter.Visible = true
		end
	else
		self.avatar.Image = ""
		self.avatarLetter.Visible = true
	end
end

function Window:_buildStatus()
	self.status = Util.new("Frame", {
		Name = "StatusBar",
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -Metrics.STATUS),
		Size = UDim2.new(1, 0, 0, Metrics.STATUS),
		ZIndex = 20,
	}, self.win)
	Util.new("Frame", {
		Name = "StatusRule",
		BackgroundColor3 = Theme.Line,
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 1),
		ZIndex = 21,
	}, self.status)

	local executor = "Executor"
	local okExec, name = pcall(function()
		if getexecutor then
			return getexecutor()
		end
		return nil
	end)
	if okExec and type(name) == "string" and name ~= "" then
		executor = name
	end

	self.executorLabel = Util.titleLabel(self.status, {
		Name = "Executor",
		Text = executor,
		TextSize = 11,
		TextColor3 = Theme.Sub,
		Position = UDim2.fromOffset(12, 10),
		Size = UDim2.fromOffset(150, 14),
		ZIndex = 21,
	})

	self.fpsLabel = Util.titleLabel(self.status, {
		Name = "FPS",
		Text = "FPS 60",
		TextSize = 11,
		TextColor3 = Theme.Sub,
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.fromOffset(54, 14),
		Position = UDim2.new(1, -254, 0.5, -7),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 21,
	})
	self.pingLabel = Util.titleLabel(self.status, {
		Name = "Ping",
		Text = "Ping 0",
		TextSize = 11,
		TextColor3 = Theme.Sub,
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.fromOffset(58, 14),
		Position = UDim2.new(1, -188, 0.5, -7),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 21,
	})
	self.playersLabel = Util.titleLabel(self.status, {
		Name = "Players",
		Text = "Players 1",
		TextSize = 11,
		TextColor3 = Theme.Sub,
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.fromOffset(72, 14),
		Position = UDim2.new(1, -110, 0.5, -7),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 21,
	})

	self.consoleButton = Util.new("TextButton", {
		Name = "ConsoleButton",
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -30, 0.5, -11),
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(74, 22),
		Text = "Console",
		TextColor3 = Theme.Text,
		TextSize = 11,
		Font = Theme.FontMed,
		AutoButtonColor = false,
		ZIndex = 21,
	}, self.status)
	Util.corner(self.consoleButton, 6)
	self.consoleButton.MouseEnter:Connect(function()
		if not self._dead then
			Util.tween(self.consoleButton, { BackgroundTransparency = 0.05 }, 0.12)
		end
	end)
	self.consoleButton.MouseLeave:Connect(function()
		if not self._dead then
			Util.tween(self.consoleButton, { BackgroundTransparency = 0.25 }, 0.12)
		end
	end)
	self.consoleButton.MouseButton1Click:Connect(function()
		if not self._dead then
			self:ToggleConsole(not self._consoleOpen)
		end
	end)

	self._statusRects = {
		Metrics.rect("StatusExecutor", 12, 0, 150, Metrics.STATUS),
		Metrics.rect("StatusFPS", self._dw - 308, 0, 54, Metrics.STATUS),
		Metrics.rect("StatusPing", self._dw - 246, 0, 58, Metrics.STATUS),
		Metrics.rect("StatusPlayers", self._dw - 182, 0, 72, Metrics.STATUS),
		Metrics.rect("StatusConsole", self._dw - 104, 0, 74, Metrics.STATUS),
	}
end

-- One console line is 16 design px, so 11 px text stays readable on a phone.
local CONSOLE_LINE = 16

function Window:_buildConsole()
	self.console = Util.new("Frame", {
		Name = "ConsolePanel",
		BackgroundColor3 = Theme.Base,
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(10, 1000),
		Size = UDim2.fromOffset(self._dw - 20, 164),
		Visible = false,
		ZIndex = 40,
	}, self.win)
	Util.corner(self.console, 10)
	Util.stroke(self.console, Theme.Line, 1, 0.88)

	Util.titleLabel(self.console, {
		Name = "ConsoleTitle",
		Text = "Console",
		Font = Theme.FontBold,
		TextSize = 12,
		Position = UDim2.fromOffset(12, 9),
		Size = UDim2.fromOffset(120, 16),
		ZIndex = 41,
	})

	self.clearButton = Util.new("TextButton", {
		Name = "Clear",
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -210, 0, 12),
		Size = UDim2.fromOffset(52, 24),
		Text = "Clear",
		TextColor3 = Theme.Sub,
		TextSize = 11,
		Font = Theme.FontMed,
		AutoButtonColor = false,
		ZIndex = 42,
	}, self.console)
	Util.corner(self.clearButton, 5)
	self.clearButton.MouseButton1Click:Connect(function()
		if not self._dead then
			self:ClearConsole()
		end
	end)

	local close = Util.new("TextButton", {
		Name = "ConsoleClose",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -44, 0, 4),
		Size = UDim2.fromOffset(40, 40),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 42,
	}, self.console)
	Icons.draw(close, "close", 16, Theme.Sub).Position = UDim2.fromOffset(12, 12)
	close.MouseButton1Click:Connect(function()
		if not self._dead then
			self:ToggleConsole(false)
		end
	end)

	-- Copy and Select sit in the panel itself, so a phone needs no keyboard.
	self.copyButton = Util.new("TextButton", {
		Name = "ConsoleCopy",
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -88, 0, 4),
		Size = UDim2.fromOffset(40, 40),
		Text = "Copy",
		TextColor3 = Theme.Text,
		TextSize = 11,
		Font = Theme.FontMed,
		AutoButtonColor = false,
		ZIndex = 42,
	}, self.console)
	Util.corner(self.copyButton, 6)
	self.copyButton.MouseButton1Click:Connect(function()
		if not self._dead then
			local ok, message = self:CopyConsole()
			self:Notify({ Title = "Console", Content = message, Type = ok and "success" or "warn" })
		end
	end)

	self.selectButton = Util.new("TextButton", {
		Name = "ConsoleSelectButton",
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -152, 0, 4),
		Size = UDim2.fromOffset(58, 40),
		Text = "Select",
		TextColor3 = Theme.Sub,
		TextSize = 11,
		Font = Theme.FontMed,
		AutoButtonColor = false,
		ZIndex = 42,
	}, self.console)
	Util.corner(self.selectButton, 6)
	self.selectButton.MouseButton1Click:Connect(function()
		if not self._dead then
			self:ShowConsoleSelection()
		end
	end)

	self.consoleList = Util.new("ScrollingFrame", {
		Name = "ConsoleLines",
		BackgroundColor3 = Theme.Sunken,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(10, 50),
		Size = UDim2.new(1, -20, 1, -60),
		ScrollingEnabled = true,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Sub,
		ScrollBarImageTransparency = 0.5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 41,
	}, self.console)
	Util.corner(self.consoleList, 6)
	self:_flushLogs()
end

function Window:_buildToasts()
	self.toastHost = Util.new("Frame", {
		Name = "Toasts",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -14, 1, -(Metrics.STATUS + 12)),
		Size = UDim2.fromOffset(250, 1),
		ZIndex = 50,
	}, self.win)

	self:_buildRestoreButton()
end

-- ==========================================================================
-- Floating restore button: shown while the hub is minimized or hidden.
-- ==========================================================================

function Window:_restoreBounds()
	local screen = self:_screenSize()
	local size = 44
	local top = 8
	local bottom = 12
	pcall(function()
		local guiService = game:GetService("GuiService")
		local inset = guiService:GetGuiInset()
		if type(inset) == "table" and tonumber(inset.Y) and inset.Y > 0 then
			-- Keep the button under the notch or island.
			top = math.max(8, math.min(inset.Y, 60))
		end
	end)
	local side = 0
	if self._mode == "landscape" then
		side = Metrics.sideInset()
	end
	local left = 8 + side
	local right = math.max(left, screen.X - 8 - side - size)
	local minY = top
	local maxY = math.max(minY, screen.Y - bottom - size)
	return left, right, minY, maxY, size, screen
end

function Window:_placeRestore(x, y, snap)
	if not self.restoreHost then
		return
	end
	local left, right, minY, maxY, size, screen = self:_restoreBounds()
	if snap then
		if x + size / 2 < screen.X / 2 then
			x = left
		else
			x = right
		end
	end
	x = Util.clamp(x, left, math.max(left, right))
	y = Util.clamp(y, minY, math.max(minY, maxY))
	self._buttonX = math.floor(x + 0.5)
	self._buttonY = math.floor(y + 0.5)
	self.restoreHost.Position = UDim2.fromOffset(self._buttonX, self._buttonY)
	ENV.FIAS_BUTTON_POS = { X = self._buttonX, Y = self._buttonY }
end

function Window:_restorePlaceSaved()
	local saved = ENV.FIAS_BUTTON_POS
	local left, right, minY, maxY = self:_restoreBounds()
	local sx, sy = nil, nil
	if type(saved) == "table" then
		sx = tonumber(saved.X)
		sy = tonumber(saved.Y)
	end
	if sx and sy and sx >= left - 0.5 and sx <= right + 0.5 and sy >= minY - 0.5 and sy <= maxY + 0.5 then
		self:_placeRestore(sx, sy, false)
	else
		-- Right edge, one third down.
		self:_placeRestore(right, minY + (maxY - minY) / 3, true)
	end
end

function Window:_syncRestoreVisibility()
	if not self.restoreHost then
		return
	end
	self.restoreHost.Visible = (self._visible == false) or (self._minimized == true)
end

function Window:_syncRestoreButton()
	if not self.restoreHost then
		return
	end
	local left, right, minY, maxY = self:_restoreBounds()
	local x = Util.clamp(self._buttonX or right, left, math.max(left, right))
	local y = Util.clamp(self._buttonY or minY, minY, maxY)
	self:_placeRestore(x, y, false)
	self:_syncRestoreVisibility()
end

function Window:_buildRestoreButton()
	self.chevronGui = self:_freshGui(self._guiName .. "Restore")
	pcall(function()
		self.chevronGui.Name = "FightSchoolUIRestore"
		self.chevronGui.DisplayOrder = 10
	end)
	local size = 44
	self.restoreHost = Util.new("Frame", {
		Name = "RestoreHost",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(size, size),
		Visible = false,
		ZIndex = 2,
	}, self.chevronGui)
	local shadow = Util.new("Frame", {
		Name = "RestoreShadow",
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 2),
		Size = UDim2.new(1, 6, 1, 6),
		ZIndex = 1,
	}, self.restoreHost)
	Util.corner(shadow, 24)
	self.restoreButton = Util.new("TextButton", {
		Name = "Restore",
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 2,
	}, self.restoreHost)
	Util.corner(self.restoreButton, 22)
	Util.stroke(self.restoreButton, Theme.Line, 1, 0.35)
	local icon = Icons.draw(self.restoreButton, "shield", 20, Theme.Accent)
	icon.Position = UDim2.fromOffset(12, 12)

	self:_restorePlaceSaved()

	local dragging = false
	local startMouse = nil
	local startX, startY = 0, 0
	local startClock = 0
	local moved = 0

	self.restoreButton.InputBegan:Connect(function(input)
		if self._dead then
			return
		end
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
			return
		end
		dragging = true
		moved = 0
		startMouse = Util.mousePosition(input)
		startX = self._buttonX or 0
		startY = self._buttonY or 0
		startClock = os.clock()
	end)

	UIS.InputChanged:Connect(function(input)
		if self._dead or not dragging then
			return
		end
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseMovement and kind ~= Enum.UserInputType.Touch then
			return
		end
		local now = Util.mousePosition(input)
		local dx = now.X - startMouse.X
		local dy = now.Y - startMouse.Y
		local distance = math.sqrt(dx * dx + dy * dy)
		if distance > moved then
			moved = distance
		end
		-- Follow the finger or cursor one to one.
		self:_placeRestore(startX + dx, startY + dy, false)
	end)

	UIS.InputEnded:Connect(function(input)
		if self._dead or not dragging then
			return
		end
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
			return
		end
		dragging = false
		local held = (os.clock() - startClock) * 1000
		if moved <= 8 and held <= 250 then
			-- A tap, not a drag.
			self:Minimize(false)
			self:SetVisible(true)
			self:Notify({ Title = "FIAS HUB", Content = "Window restored.", Type = "info" })
		else
			self:_placeRestore(self._buttonX or 0, self._buttonY or 0, true)
		end
	end)
end

-- ==========================================================================
-- Layout, dragging and resizing
-- ==========================================================================

function Window:FireModeChanged()
	if type(self.OnModeChange) == "function" then
		local ok, err = pcall(self.OnModeChange, self._mode)
		if not ok then
			warnErr("OnModeChange", err)
		end
	end
end

function Window:_applyLayout()
	if self._dead or not self.win or self._layingOut then
		return
	end
	self._layingOut = true
	local vp = Metrics.viewport()
	local mode = Metrics.mode(vp)
	local previousMode = self._mode
	self._mode = mode
	self._phone = mode ~= "desktop"
	Metrics.configure(mode)
	if previousMode and previousMode ~= mode then
		-- A new orientation starts from the screen size again.
		self._fitFactor = 1
		self._shiftX = 0
		self._shiftY = 0
	end
	local d = Metrics.dims(mode)
	self._dims = d
	local sizeMul = (self._scaleMul or 1) * (self._sizeMul or 1)
	local geom = Metrics.geometry(self._dw, self._dh, vp, sizeMul)
	self._dw, self._dh = geom.dw, geom.dh
	local viewScale = geom.scale
	local fitX = (vp.X - d.MARGIN * 2) / math.max(self._dw, 1)
	local fitY = (vp.Y - d.MARGIN * 2) / math.max(self._dh, 1)
	viewScale = math.min(viewScale, fitX, fitY)
	-- The measured fit pass can shrink the drawn size below the fit size.
	viewScale = viewScale * (self._fitFactor or 1)
	self._scale = viewScale
	self._vp = vp
	self._geom = geom
	local b = geom.blocks

	self._scaleObj.Scale = viewScale
	self.win.ClipsDescendants = not self._phone
	self.win.Size = UDim2.fromOffset(self._dw, self._minimized and d.HEADER or self._dh)
	self.shadow.Visible = not self._phone
	self.shadow.Size = UDim2.fromOffset(self._dw + 24, (self._minimized and d.HEADER or self._dh) + 24)
	self.win.AnchorPoint = Vector2.new(0.5, 0.5)
	self:_applyPosition()

	self.header.Visible = true
	self.header.Position = UDim2.fromOffset(b.header.x, d.TOP)
	self.header.Size = UDim2.fromOffset(b.header.w, d.HEADER)
	self.status.Visible = not self._minimized
	self.status.Position = UDim2.fromOffset(b.status.x, self._dh - d.BOTTOM - d.STATUS)
	self.status.Size = UDim2.fromOffset(b.status.w, d.STATUS)
	self.sidebar.Visible = (not self._minimized) and (mode ~= "portrait")
	self.chipList.Visible = (mode == "portrait") and (not self._minimized)
	self.console.Visible = self._consoleOpen and (not self._minimized)
	self.resizeGrip.Visible = (self._mode == "landscape") or (not self._phone)
	if self._mode == "landscape" then
		self.resizeGrip.Size = UDim2.fromOffset(34, 34)
		self.resizeGrip.Position = UDim2.new(1, -38, 1, -38)
	else
		self.resizeGrip.Size = UDim2.fromOffset(22, 22)
		self.resizeGrip.Position = UDim2.new(1, -4, 1, -4)
	end

	-- Sideways the sidebar runs the full height under the header. The profile
	-- card steps aside so all 9 categories fit without clipping.
	local profile = mode ~= "landscape"
	if self.avatar then
		self.avatar.Visible = profile
	end
	if self.playerLabel then
		self.playerLabel.Visible = profile
	end
	if self.playerSub then
		self.playerSub.Visible = profile
	end
	if self.sidebarRule then
		self.sidebarRule.Visible = profile
	end
	if b.sidebar then
		self.sidebar.Position = UDim2.fromOffset(b.sidebar.x, b.sidebar.y)
		self.sidebar.Size = UDim2.fromOffset(b.sidebar.w, b.sidebar.h)
	end
	if self.categoryList then
		if mode == "landscape" then
			self.categoryList.Position = UDim2.fromOffset(0, 4)
			self.categoryList.Size = UDim2.new(1, 0, 1, -8)
		else
			self.categoryList.Position = UDim2.fromOffset(0, 76)
			self.categoryList.Size = UDim2.new(1, 0, 1, -84)
		end
	end
	if mode == "portrait" then
		self.chipList.Position = UDim2.fromOffset(0, d.TOP + d.HEADER)
		self.chipList.Size = UDim2.new(1, 0, 0, d.CHIPS)
	end
	self.content.Position = UDim2.fromOffset(b.content.x, b.content.y)
	self.content.Size = UDim2.fromOffset(b.content.w, b.content.h)

	-- A rotation changes the row height and the card columns, so restack now.
	if previousMode and previousMode ~= mode then
		for _, cat in ipairs(self._categories) do
			for _, card in ipairs(cat._cards or {}) do
				card:_relayout()
			end
		end
		self._needsModeLog = true
	end
	self:_layoutSidebar()

	self:_layoutHeader()
	self:_layoutStatus(vp)
	self:_layoutConsole()
	self:_stackActivePage()
	self:_layoutChips()
	self.content.Visible = true
	self:_styleText()

	if self._search ~= "" then
		self:_applySearch()
	end
	self._layingOut = false
	-- Fit by measurement, so a wrong viewport report cannot leave the window
	-- bigger than the real screen.
	self:_fitMeasured()
	self:_syncRestoreButton()
	self:_checkRects()
end

-- ==========================================================================
-- The content rect must be real. If it is not, say so and make it real.
-- ==========================================================================

function Window:_rectText(name, inst)
	local px, py, sw, sh, ax, ay, aw, ah, visible = 0, 0, 0, 0, 0, 0, 0, 0, false
	if inst then
		pcall(function()
			px = inst.Position.X.Offset
			py = inst.Position.Y.Offset
			sw = inst.Size.X.Offset
			sh = inst.Size.Y.Offset
			ax = inst.AbsolutePosition.X
			ay = inst.AbsolutePosition.Y
			aw = inst.AbsoluteSize.X
			ah = inst.AbsoluteSize.Y
			visible = inst.Visible
		end)
	end
	return string.format("%s pos=(%.0f,%.0f) size=(%.0f,%.0f) abs=(%.0f,%.0f) absSize=(%.0f,%.0f) visible=%s",
		name, px, py, sw, sh, ax, ay, aw, ah, tostring(visible))
end

function Window:ContentRect()
	local w, h = 0, 0
	if self.content then
		pcall(function()
			w = self.content.AbsoluteSize.X
			h = self.content.AbsoluteSize.Y
		end)
	end
	return w, h
end

function Window:_contentBlocks()
	local d = self._dims or Metrics.dims(self._mode or "portrait")
	local b = self._geom and self._geom.blocks
	local sidebarW = (b and b.content and b.content.x) or d.SIDEBAR or 0
	local headerH = (b and b.content and b.content.y) or (d.TOP or 0) + d.HEADER
	local statusH = (d.STATUS or 0) + (d.BOTTOM or 0)
	return sidebarW, headerH, statusH
end

function Window:_checkRects()
	if self._dead or not self.content then
		return
	end
	warn("FIAS " .. self:_rectText("content", self.content))
	local w, h = self:ContentRect()
	if w < 40 or h < 40 then
		local sidebarW, headerH, statusH = self:_contentBlocks()
		pcall(function()
			self.content.Position = UDim2.fromOffset(sidebarW, headerH)
			self.content.Size = UDim2.new(1, -sidebarW, 1, -headerH - statusH)
		end)
		warn("FIAS content force-sized")
		w, h = self:ContentRect()
	end
	local page = self._active and self._active._page
	if page and not self._auto then
		warn("FIAS " .. self:_rectText("page " .. tostring(self._active.Name), page))
		local pw, ph = 0, 0
		pcall(function()
			pw = page.AbsoluteSize.X
			ph = page.AbsoluteSize.Y
		end)
		if pw < 40 or ph < 40 then
			pcall(function()
				page.Size = UDim2.new(1, -12, 0, 0)
			end)
			warn("FIAS page force-sized")
			pcall(function()
				pw = page.AbsoluteSize.X
				ph = page.AbsoluteSize.Y
			end)
		end
	end
	if w < 40 or h < 40 then
		self:_usePlainColumn()
	end
end

-- The last resort: the cards go into a frame that hangs off the window itself.
function Window:_usePlainColumn()
	if self._plain then
		return self._plain
	end
	local _, headerH, statusH = self:_contentBlocks()
	warn("FIAS plain column used")
	local frame = Util.new("ScrollingFrame", {
		Name = "PlainColumn",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, headerH),
		Size = UDim2.new(1, 0, 1, -headerH - statusH),
		CanvasSize = UDim2.fromOffset(0, 4000),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 40,
	}, self.win)
	self._plain = frame
	if self._auto then
		Util.new("UIListLayout", {
			Name = "PlainList",
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 12),
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Top,
		}, frame)
		if self._active then
			for _, card in ipairs(self._active._cards or {}) do
				if card.Frame then
					pcall(function()
						card.Frame.Parent = frame
					end)
				end
			end
		end
		return frame
	end
	local page = self._active and self._active._page
	if page then
		pcall(function()
			page.Parent = frame
			page.Position = UDim2.fromOffset(0, 0)
			page.Size = UDim2.new(1, 0, 0, 0)
			page.Visible = true
		end)
	end
	return frame
end

-- ==========================================================================
-- Measured fit: the ScreenGui is the space the window is drawn in, so it is
-- the screen. The camera report is only a hint.
-- ==========================================================================

function Window:_screenSize()
	if Metrics._screenOverride then
		return Vector2.new(Metrics._screenOverride.X, Metrics._screenOverride.Y)
	end
	local size = nil
	pcall(function()
		size = self.gui and self.gui.AbsoluteSize
	end)
	if size and tonumber(size.X) and tonumber(size.Y) and size.X > 0 and size.Y > 0 then
		return Vector2.new(size.X, size.Y)
	end
	if LP then
		pcall(function()
			local pg = LP:FindFirstChildOfClass("PlayerGui")
			size = pg and pg.AbsoluteSize
		end)
		if size and tonumber(size.X) and tonumber(size.Y) and size.X > 0 and size.Y > 0 then
			return Vector2.new(size.X, size.Y)
		end
	end
	if Metrics._vpOverride then
		return Vector2.new(Metrics._vpOverride.X, Metrics._vpOverride.Y)
	end
	return Metrics.viewport()
end

function Window:_windowOnScreen()
	local scale = math.max(self._scale or 1, 0.01)
	local d = Metrics.dims(self._mode)
	local w = self._dw * scale
	local h = (self._minimized and d.HEADER or self._dh) * scale
	local ok, abs = pcall(function()
		return self.win and self.win.AbsoluteSize
	end)
	if ok and abs and tonumber(abs.X) and tonumber(abs.Y) and abs.X > 0 and abs.Y > 0 then
		-- A frame cannot be bigger than its size times the scale. Take the
		-- smaller number when a stub or an executor reports a larger one.
		w = math.min(abs.X, w)
		h = math.min(abs.Y, h)
	end
	return w, h
end

function Window:_fitMeasured()
	if self._dead or not self.win or self._fitting then
		return
	end
	self._fitting = true
	local screen = self:_screenSize()
	local margin = Metrics.SIZE_FIT_MARGIN
	for _ = 1, 3 do
		local w, h = self:_windowOnScreen()
		if w <= screen.X - margin and h <= screen.Y - margin then
			break
		end
		local rx = (screen.X - margin) / math.max(w, 1)
		local ry = (screen.Y - margin) / math.max(h, 1)
		local factor = math.min(rx, ry) * 0.995
		if factor >= 0.999 or factor <= 0 then
			break
		end
		self._fitFactor = math.max((self._fitFactor or 1) * factor, 0.05)
		self:_applyLayout()
	end
	self:_clampWindow()
	local w, h = self:_windowOnScreen()
	self._fitOK = (w <= screen.X - margin + 0.5 and h <= screen.Y - margin + 0.5)
	self._fitting = false
	if self._needsModeLog then
		self._needsModeLog = false
		if not Metrics._vpOverride then
			self:_logMode()
		end
		self:FireModeChanged()
	end
end

function Window:_clampWindow()
	if not self.win then
		return
	end
	local screen = self:_screenSize()
	local w, h = self:_windowOnScreen()
	local x, y = 0, 0
	if self._phone then
		x = (screen.X - w) / 2 + (self._shiftX or 0)
		y = (screen.Y - h) / 2 + (self._shiftY or 0)
	else
		local ok, pos = pcall(function()
			return self.win.AbsolutePosition
		end)
		if not ok or not pos or not tonumber(pos.X) then
			return
		end
		x, y = pos.X, pos.Y
	end
	local dx, dy = 0, 0
	if x < 4 then
		dx = 4 - x
	elseif x + w > screen.X - 4 then
		dx = (screen.X - 4) - (x + w)
	end
	if y < 4 then
		dy = 4 - y
	elseif y + h > screen.Y - 4 then
		dy = (screen.Y - 4) - (y + h)
	end
	if dx ~= 0 or dy ~= 0 then
		self._shiftX = (self._shiftX or 0) + dx
		self._shiftY = (self._shiftY or 0) + dy
		if self._phone then
			self.win.Position = UDim2.new(0.5, self._shiftX, 0.5, self._shiftY)
		else
			self.win.Position = UDim2.new(0.5, dx, 0.5, dy)
		end
	end
end

-- Where the window really is on screen, measured. Used by the fit pass and
-- by the fit test.
function Window:Measure()
	local screen = self:_screenSize()
	local w, h = self:_windowOnScreen()
	local x = (screen.X - w) / 2 + (self._shiftX or 0)
	local y = (screen.Y - h) / 2 + (self._shiftY or 0)
	if not self._phone then
		local ok, pos = pcall(function()
			return self.win and self.win.AbsolutePosition
		end)
		if ok and pos and tonumber(pos.X) then
			x, y = pos.X, pos.Y
		end
	end
	return {
		x = x,
		y = y,
		w = w,
		h = h,
		screenX = screen.X,
		screenY = screen.Y,
		fits = (x >= 4 - 0.5 and y >= 4 - 0.5 and x + w <= screen.X - 4 + 0.5 and y + h <= screen.Y - 4 + 0.5),
	}
end

-- Force a screen size, apply the layout and measure it. For tests and for
-- checking a phone that reports a wrong viewport.
function Window:CheckFit(screen)
	if type(screen) == "table" and screen.X then
		screen = Vector2.new(screen.X, screen.Y or 0)
	end
	local previous = Metrics._screenOverride
	Metrics._screenOverride = screen
	local ok, err = pcall(function()
		self:_applyLayout()
	end)
	local measured = self:Measure()
	Metrics._screenOverride = previous
	pcall(function()
		self:_applyLayout()
	end)
	if not ok then
		measured.fits = false
		measured.error = tostring(err)
	end
	return measured
end

function Window:_logMode()
	if self._dead then
		return
	end
	local screen = self:_screenSize()
	local reported = Metrics.viewport()
	local w, h = self:_windowOnScreen()
	local fits = (w <= screen.X - Metrics.SIZE_FIT_MARGIN + 0.5 and h <= screen.Y - Metrics.SIZE_FIT_MARGIN + 0.5)
	self:Log(string.format("UI mode: %s  gui: %dx%d  viewport: %dx%d  scale: %.2f  fits: %s",
		tostring(self._mode), Util.round(screen.X), Util.round(screen.Y),
		Util.round(reported.X), Util.round(reported.Y), self._scale or 1,
		fits and "yes" or "no"), "info")
end

function Window:_styleText()
	if not self.gui then
		return
	end
	local scale = math.max(self._scale or 1, 0.01)
	-- Phone: keep the set size and let the UIScale shrink it. Clamp only the
	-- result on screen to 11..15 px. No blanket floor, so rows stay their size.
	local minPx, maxPx = 11, 15
	local ok, list = pcall(function()
		return self.gui:GetDescendants()
	end)
	if not ok or not list then
		return
	end
	for _, item in ipairs(list) do
		local isText = false
		pcall(function()
			isText = item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox")
		end)
		if isText then
			local base = nil
			pcall(function()
				base = item:GetAttribute("FIAS_BaseTextSize")
			end)
			if not base then
				base = item.TextSize
				pcall(function()
					item:SetAttribute("FIAS_BaseTextSize", base)
				end)
			end
			if type(base) == "number" then
				local target = base
				if self._phone then
					local px = base * scale
					if px < minPx then
						px = minPx
					elseif px > maxPx then
						px = maxPx
					end
					target = px / scale
				end
				pcall(function()
					item.TextSize = target
				end)
			end
		end
	end
end

function Window:_bindLayoutSignals()
	pcall(function()
		local camera = workspace.CurrentCamera
		if camera then
			self._vpConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				if not self._dead then
					self:_applyLayout()
				end
			end)
		end
		local gui = self.gui
		if gui then
			self._absConn = gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				if not self._dead then
					self:_applyLayout()
				end
			end)
		end
	end)
	task.defer(function()
		if not self._dead then
			self:_applyLayout()
			task.delay(0.5, function()
				if not self._dead then
					self:_applyLayout()
				end
			end)
		end
	end)
end

local function centerButtonIcon(btn, btnSize, iconSize)
	local ok, children = pcall(function()
		return btn:GetChildren()
	end)
	if not ok or not children then
		return
	end
	for _, child in ipairs(children) do
		local isImage = false
		pcall(function()
			isImage = child:IsA("ImageLabel")
		end)
		if isImage then
			pcall(function()
				child.Position = UDim2.fromOffset((btnSize - iconSize) / 2, (btnSize - iconSize) / 2)
			end)
		end
	end
end

function Window:_layoutHeader()
	local dw = self._dw
	local d = Metrics.dims(self._mode)
	local side = (self._geom and self._geom.side) or 0
	local landscape = self._mode == "landscape"
	-- The game puts its own buttons in the top corners on a phone. Drop the
	-- header controls 8 px in landscape so they are not under them.
	local drop = landscape and 8 or 0
	local logoSize = landscape and 22 or 28
	if self.logo then
		self.logo.Size = UDim2.fromOffset(logoSize, logoSize)
		self.logo.Position = UDim2.fromOffset(landscape and 10 or 14, d.TOP + (d.HEADER - logoSize) / 2 + drop)
	end
	if landscape then
		-- 32 px buttons, never under 30 px on screen, and clear of the edges.
		local bw = Util.clamp(math.max(d.HDR_BTN, 30 / math.max(self._scale or 1, 0.01)), 30, d.HEADER - 4)
		local by = d.TOP + (d.HEADER - bw) / 2 + drop
		local closeX = -8 - bw
		self.closeButton.Size = UDim2.fromOffset(bw, bw)
		self.closeButton.Position = UDim2.new(1, closeX, 0, by)
		self.minButton.Size = UDim2.fromOffset(bw, bw)
		self.minButton.Position = UDim2.new(1, closeX - 6 - bw, 0, by)
		centerButtonIcon(self.closeButton, bw, 13)
		centerButtonIcon(self.minButton, bw, 13)
		self.titleLabel.TextSize = 12
		self.titleLabel.Size = UDim2.fromOffset(56, 16)
		self.titleLabel.Position = UDim2.fromOffset(38, d.TOP + (d.HEADER - 16) / 2 + drop)
		self.searchBox.Position = UDim2.fromOffset(100, d.TOP + (d.HEADER - 26) / 2 + drop)
		self.searchBox.Size = UDim2.fromOffset(math.max(dw - side * 2 + closeX - 6 - bw - 8 - 100, 90), 26)
		self.searchInput.PlaceholderText = "Search"
	elseif self._phone then
		-- 36 px buttons stay above 34 px on screen and clear of the notch.
		local bw = math.min(math.max(d.HDR_BTN, 34 / math.max(self._scale or 1, 0.01)), d.HEADER - 4)
		local by = d.TOP + (d.HEADER - bw) / 2
		local closeX = -8 - bw
		self.closeButton.Size = UDim2.fromOffset(bw, bw)
		self.closeButton.Position = UDim2.new(1, closeX, 0, by)
		self.minButton.Size = UDim2.fromOffset(bw, bw)
		self.minButton.Position = UDim2.new(1, closeX - 6 - bw, 0, by)
		centerButtonIcon(self.closeButton, bw, 14)
		centerButtonIcon(self.minButton, bw, 14)
		self.titleLabel.TextSize = 13
		self.titleLabel.Size = UDim2.fromOffset(62, 18)
		self.titleLabel.Position = UDim2.fromOffset(48, d.TOP + (d.HEADER - 18) / 2)
		self.searchBox.Position = UDim2.fromOffset(112, d.TOP + (d.HEADER - 30) / 2)
		self.searchBox.Size = UDim2.fromOffset(math.max(dw + closeX - 6 - bw - 8 - 112, 80), 30)
		self.searchInput.PlaceholderText = "Search"
	else
		self.titleLabel.TextSize = 15
		self.titleLabel.Size = UDim2.fromOffset(180, 18)
		self.titleLabel.Position = UDim2.fromOffset(50, 10)
		self.closeButton.Size = UDim2.fromOffset(26, 26)
		self.closeButton.Position = UDim2.new(1, -14, 0, 13)
		self.minButton.Size = UDim2.fromOffset(26, 26)
		self.minButton.Position = UDim2.new(1, -48, 0, 13)
		centerButtonIcon(self.closeButton, 26, 14)
		centerButtonIcon(self.minButton, 26, 14)
		self.searchBox.Position = UDim2.fromOffset((dw - 210) / 2, 10)
		self.searchBox.Size = UDim2.fromOffset(210, 32)
		self.searchInput.PlaceholderText = "Search features..."
	end
	self.versionLabel.Visible = not self._phone
end

function Window:_statusRectsFor(dw, mode)
	mode = Metrics.normalizeMode(mode)
	local d = Metrics.dims(mode)
	if mode == "portrait" or mode == "landscape" then
		-- Right to left: console, players, ping, FPS. They fit a 24 px bar.
		return {
			Metrics.rect("StatusFPS", dw - 256, 0, 54, d.STATUS),
			Metrics.rect("StatusPing", dw - 198, 0, 58, d.STATUS),
			Metrics.rect("StatusPlayers", dw - 136, 0, 60, d.STATUS),
			Metrics.rect("StatusConsole", dw - 70, 0, 62, d.STATUS),
		}
	end
	return {
		Metrics.rect("StatusExecutor", 12, 0, 150, d.STATUS),
		Metrics.rect("StatusFPS", dw - 308, 0, 54, d.STATUS),
		Metrics.rect("StatusPing", dw - 246, 0, 58, d.STATUS),
		Metrics.rect("StatusPlayers", dw - 182, 0, 72, d.STATUS),
		Metrics.rect("StatusConsole", dw - 104, 0, 74, d.STATUS),
	}
end

function Window:_layoutStatus(vp)
	local dw = self._dw
	if self._mode == "portrait" or self._mode == "landscape" then
		self.fpsLabel.AnchorPoint = Vector2.new(1, 0.5)
		self.pingLabel.AnchorPoint = Vector2.new(1, 0.5)
		self.playersLabel.AnchorPoint = Vector2.new(1, 0.5)
		self.consoleButton.AnchorPoint = Vector2.new(1, 0)
		self.fpsLabel.Size = UDim2.fromOffset(54, 14)
		self.pingLabel.Size = UDim2.fromOffset(58, 14)
		self.playersLabel.Size = UDim2.fromOffset(60, 14)
		self.fpsLabel.Position = UDim2.new(1, -200, 0.5, -7)
		self.pingLabel.Position = UDim2.new(1, -140, 0.5, -7)
		self.playersLabel.Position = UDim2.new(1, -76, 0.5, -7)
		self.consoleButton.Size = UDim2.fromOffset(62, 18)
		self.consoleButton.Position = UDim2.new(1, -8, 0.5, -9)
	else
		self.fpsLabel.AnchorPoint = Vector2.new(1, 0.5)
		self.pingLabel.AnchorPoint = Vector2.new(1, 0.5)
		self.playersLabel.AnchorPoint = Vector2.new(1, 0.5)
		self.consoleButton.AnchorPoint = Vector2.new(1, 0)
		self.fpsLabel.Size = UDim2.fromOffset(54, 14)
		self.pingLabel.Size = UDim2.fromOffset(58, 14)
		self.playersLabel.Size = UDim2.fromOffset(72, 14)
		self.fpsLabel.Position = UDim2.new(1, -254, 0.5, -7)
		self.pingLabel.Position = UDim2.new(1, -188, 0.5, -7)
		self.playersLabel.Position = UDim2.new(1, -110, 0.5, -7)
		self.consoleButton.Size = UDim2.fromOffset(74, 22)
		self.consoleButton.Position = UDim2.new(1, -30, 0.5, -11)
	end
	self.executorLabel.Visible = self._mode == "desktop"
	local side = (self._geom and self._geom.side) or 0
	self._statusRects = self:_statusRectsFor(dw - side * 2, self._mode)
end

function Window:_layoutConsole()
	if not self.console then
		return
	end
	local d = Metrics.dims(self._mode)
	local side = (self._geom and self._geom.side) or 0
	local w = math.min(math.max(self._dw - side * 2 - 20, 120), math.max(self._dw - 20, 120))
	-- Never taller than the room between the header and the status bar.
	local room = self._dh - d.TOP - d.HEADER - d.BOTTOM - d.STATUS - 20
	local h = math.min(190, math.max(room, 80))
	self.console.Size = UDim2.fromOffset(w, h)
	self.console.Position = UDim2.fromOffset(10 + side, self._dh - d.BOTTOM - d.STATUS - h - 10)
	self.console.Visible = self._consoleOpen and not self._minimized
end

function Window:_layoutChips()
	-- The sidebar does the category job in landscape, so there is no chip row.
	if self._mode ~= "portrait" then
		return
	end
	local d = Metrics.dims("portrait")
	local h = d.CHIP
	local y = (d.CHIPS - h) / 2
	local x = 10
	for _, cat in ipairs(self._categories) do
		local chip = cat._chip
		if chip then
			local w = cat._chipWidth or 96
			chip.Position = UDim2.fromOffset(x, y)
			chip.Size = UDim2.fromOffset(w, h)
			if cat._chipIcon then
				pcall(function()
					cat._chipIcon.Position = UDim2.fromOffset(10, (h - 13) / 2)
				end)
			end
			x = x + w + 8
		end
	end
	self.chipList.CanvasSize = UDim2.fromOffset(x + 8, 0)
end

function Window:_layoutSidebar()
	local mode = self._mode or (self._phone and "portrait" or "desktop")
	if mode == "landscape" then
		-- 132 wide, an 18 px icon and one line of text. Rows are short enough
		-- that all 9 categories fit without scrolling.
		local d = Metrics.dims("landscape")
		local icon = d.ICON or 18
		local count = math.max(#self._categories, 1)
		local sideH = (self._geom and self._geom.blocks and self._geom.blocks.sidebar and self._geom.blocks.sidebar.h) or 306
		-- Shorten the rows when there are many categories, so the whole list
		-- always fits under the header without clipping.
		local room = math.max(sideH - 8, 40)
		local stride = Util.clamp(math.floor(room / count), 22, d.SIDEBAR_STRIDE or 32)
		local rowH = math.max(stride - 2, 20)
		local y = 4
		for _, cat in ipairs(self._categories) do
			local btn = cat._button
			if btn then
				btn.Position = UDim2.fromOffset(6, y)
				btn.Size = UDim2.fromOffset(d.SIDEBAR - 12, rowH)
				if cat._icon then
					cat._icon.Size = UDim2.fromOffset(icon, icon)
					cat._icon.Position = UDim2.fromOffset(8, (rowH - icon) / 2)
				end
				if cat._label then
					cat._label.Position = UDim2.fromOffset(34, 0)
					cat._label.Size = UDim2.new(1, -38, 1, 0)
				end
				if cat._bar then
					cat._bar.Position = UDim2.fromOffset(0, (rowH - 16) / 2)
				end
				y = y + stride
			end
		end
		self.categoryList.CanvasSize = UDim2.fromOffset(0, y + 2)
		return
	end
	local y = 0
	for _, cat in ipairs(self._categories) do
		local btn = cat._button
		if btn then
			btn.Position = UDim2.fromOffset(10, y)
			btn.Size = UDim2.fromOffset(Metrics.SIDEBAR - 20, 28)
			if cat._icon then
				cat._icon.Size = UDim2.fromOffset(15, 15)
				cat._icon.Position = UDim2.fromOffset(11, 6)
			end
			if cat._label then
				cat._label.Position = UDim2.fromOffset(34, 0)
				cat._label.Size = UDim2.new(1, -38, 1, 0)
			end
			if cat._bar then
				cat._bar.Position = UDim2.fromOffset(0, 6)
			end
			y = y + 32
		end
	end
	self.categoryList.CanvasSize = UDim2.fromOffset(0, y + 4)
end

function Window:_applyPosition(animate)
	if not self.win then
		return
	end
	if self._phone then
		-- Centred, so the window is never under the notch or off the bottom.
		self.win.Position = UDim2.new(0.5, self._shiftX or 0, 0.5, self._shiftY or 0)
		self.shadow.Position = self.win.Position
		return
	end
	local vp = self._vp or Metrics.viewport()
	local s = self._scale
	local maxX = math.max(0, vp.X / s / 2 - 60)
	local maxY = math.max(0, vp.Y / s / 2 - 40)
	self._ox = Util.clamp(self._ox, -maxX, maxX)
	self._oy = Util.clamp(self._oy, -maxY, maxY)
	local pos = UDim2.new(0.5, self._ox * s, 0.5, self._oy * s)
	if animate then
		if self._posTween then
			pcall(function()
				self._posTween:Cancel()
			end)
		end
		local ok, tween = pcall(function()
			return TweenService:Create(self.win, TweenInfo.new(0.06), { Position = pos })
		end)
		if ok and tween then
			self._posTween = tween
			tween:Play()
		else
			self.win.Position = pos
		end
	else
		self.win.Position = pos
	end
	self.shadow.Position = pos
end

function Window:_makeDraggable(handle)
	local dragging = false
	local startMouse = nil
	local startX, startY = 0, 0
	local moved = false

	handle.InputBegan:Connect(function(input)
		if self._dead then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			if self._searchRect and Util.inRect(self._searchRect, input.Position.X, input.Position.Y) then
				return
			end
			dragging = true
			moved = false
			startMouse = Util.mousePosition(input)
			startX, startY = self._ox, self._oy
		end
	end)

	UIS.InputChanged:Connect(function(input)
		if self._dead or not dragging then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.Touch then
			local now = Util.mousePosition(input)
			local dx = (now.X - startMouse.X) / self._scale
			local dy = (now.Y - startMouse.Y) / self._scale
			if math.abs(dx) + math.abs(dy) > 1 then
				moved = true
			end
			self._ox = startX + dx
			self._oy = startY + dy
			self:_applyPosition(true)
		end
	end)

	local function stop()
		if not dragging then
			return
		end
		dragging = false
		if moved then
			self:_saveLayout()
		end
	end
	UIS.InputEnded:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			stop()
		end
	end)
end

function Window:_makeResizable(grip)
	local resizing = false
	local startMouse = nil
	local startW, startH = 0, 0
	local startSize = 1

	grip.InputBegan:Connect(function(input)
		if self._dead or self._minimized then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			resizing = true
			startMouse = Util.mousePosition(input)
			startW, startH = self._dw, self._dh
			startSize = self._sizeMul or 1
		end
	end)

	UIS.InputChanged:Connect(function(input)
		if self._dead or not resizing then
			return
		end
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseMovement and kind ~= Enum.UserInputType.Touch then
			return
		end
		local now = Util.mousePosition(input)
		if self._phone then
			-- Landscape: the grip changes the UI scale, so the window still fits.
			local delta = ((now.X - startMouse.X) + (now.Y - startMouse.Y)) / 400
			self:SetSizeScale(startSize * (1 + delta))
			return
		end
		self._dw = startW + (now.X - startMouse.X) / self._scale
		self._dh = startH + (now.Y - startMouse.Y) / self._scale
		self:_applyLayout()
		self:_applyPosition()
	end)

	UIS.InputEnded:Connect(function(input)
		if not resizing then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			resizing = false
			self:_saveLayout()
		end
	end)
end

function Window:Minimize(state)
	state = state == true
	if self._dead or self._minimized == state then
		return
	end
	self._minimized = state
	if self.content then
		self.content.Visible = not state
	end
	if state then
		self.status.Visible = false
		self.sidebar.Visible = false
		self.chipList.Visible = false
		self.console.Visible = false
	end
	-- Minimized: the floating button stands in for the window.
	if self.win then
		self.win.Visible = not state
		if not state then
			self.win.Visible = self._visible ~= false
		end
	end
	self:_syncRestoreVisibility()
	local target = state and Metrics.HEADER or self._dh
	self._scaleObj.Scale = self._scale
	Util.tween(self.win, { Size = UDim2.fromOffset(self._dw, target) }, 0.22, Enum.EasingStyle.Quart)
	self.shadow.Size = UDim2.fromOffset((self._dw + 48) * self._scale, (target + 48) * self._scale)
	if not state then
		self:_applyLayout()
	end
end

function Window:ToggleConsole(state)
	if state == nil then
		state = not self._consoleOpen
	end
	if self._dead then
		return
	end
	self._consoleOpen = state == true
	if not self.console then
		return
	end
	if self._consoleOpen then
		self.console.Visible = true
		self:_layoutConsole()
		local side = (self._geom and self._geom.side) or 0
		local dims = Metrics.dims(self._mode)
		local openY = self._dh - dims.BOTTOM - dims.STATUS - self.console.Size.Y.Offset - 10
		Util.tween(self.console, { Position = UDim2.fromOffset(10 + side, openY) }, 0.2, Enum.EasingStyle.Quart)
		self:_scrollConsole()
	else
		Util.tween(self.console, { Position = UDim2.fromOffset(10, self._dh - Metrics.STATUS) }, 0.16)
		task.delay(0.17, function()
			if not self._dead and not self._consoleOpen and self.console then
				self.console.Visible = false
			end
		end)
	end
end
-- ==========================================================================
-- Content area
-- ==========================================================================

Metrics.ROW = 46
Metrics.FEATURE = 44
Metrics.BUTTON = 44
Metrics.LABEL = 20
Metrics.DIVIDER = 14
Metrics.SECTION = 26
Metrics.CARD_PAD = 12
Metrics.CARD_GAP = 12
Metrics.ROW_GAP = 6

function Window:_buildContent()
	self.content = Util.new("ScrollingFrame", {
		Name = "Content",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(Metrics.SIDEBAR, Metrics.HEADER),
		Size = UDim2.new(0, 0, 0, 0),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Sub,
		ScrollBarImageTransparency = 0.55,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ClipsDescendants = true,
		ZIndex = 5,
	}, self.win)
	if self._auto then
		-- No page layer: the cards sit straight in the content and Roblox
		-- stacks them. The canvas follows those cards.
		self.content.AutomaticCanvasSize = Enum.AutomaticSize.Y
		self.content.CanvasSize = UDim2.fromOffset(0, 0)
		Util.new("UIListLayout", {
			Name = "AutoList",
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 12),
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Top,
		}, self.content)
		self._holder = Util.new("Frame", {
			Name = "CardHolder",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(0, 0),
			Visible = false,
			ZIndex = 1,
		}, self.win)
	end

	self.searchPage = Util.new("Frame", {
		Name = "SearchPage",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		Visible = false,
		ZIndex = 5,
	}, self.content)
	self._searchPage = self.searchPage
	self._searchEntries = {}

	self.resizeGrip = Util.new("TextButton", {
		Name = "ResizeGrip",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -4),
		Size = UDim2.fromOffset(22, 22),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 30,
	}, self.win)
	Icons.draw(self.resizeGrip, "resize", 14, Theme.Muted).Position = UDim2.fromOffset(6, 6)
	self:_makeResizable(self.resizeGrip)
end

function Metrics.columns(width, pad, gap, twoColumnAtWidth)
	local inner = math.max(width - pad * 2, 1)
	local roomy = inner >= Metrics.MIN_CARD_W * 2 + gap
	-- Landscape asks for one column until the whole content box is 620 wide.
	if twoColumnAtWidth and width < twoColumnAtWidth then
		roomy = false
	end
	if roomy then
		return 2, (inner - gap) / 2
	end
	return 1, inner
end

function Window:_stackPage(category)
	if self._auto then
		return 0
	end
	if not category or not category._page then
		return 0
	end
	local page = category._page
	local d = Metrics.dims(self._mode)
	local width = self._dw
	if self._geom and self._geom.blocks and self._geom.blocks.content then
		width = self._geom.blocks.content.w
	end
	local cols, colW = 1, math.max(width - d.PAD * 2, 1)
	if self._mode == "landscape" then
		cols, colW = Metrics.columns(width, d.PAD, d.CARD_GAP, Metrics.LAND_CARD_COLS_AT)
	elseif self._phone then
		-- One column unless the content is wide enough for two cards.
		cols, colW = Metrics.columns(width, d.PAD, d.CARD_GAP)
	end
	local cards = category._cards or {}
	local y = d.PAD + ((self._mode == "landscape") and 8 or 0)
	local rowH = 0
	for i, card in ipairs(cards) do
		local col = 0
		if cols == 2 then
			col = (i - 1) % 2
		end
		card.Frame.Position = UDim2.fromOffset(d.PAD + col * (colW + d.CARD_GAP), y)
		card.Frame.Size = UDim2.fromOffset(colW, card._h)
		if card._h > rowH then
			rowH = card._h
		end
		if cols == 1 or i % cols == 0 then
			y = y + rowH + d.CARD_GAP
			rowH = 0
		end
	end
	if cols == 2 and #cards % 2 == 1 then
		y = y + rowH + d.CARD_GAP
	end
	local total = y
	-- page is a Frame: only Size exists here. The outer Content
	-- ScrollingFrame carries CanvasSize.
	page.Size = UDim2.new(1, 0, 0, math.max(total, 1))
	return total
end

function Window:_stackActivePage()
	if self._dead then
		return
	end
	if self._auto then
		if not self._active and self._categories[1] then
			self._active = self._categories[1]
		end
		for _, cat in ipairs(self._categories) do
			local host = self._plain or self.content
		local target = (cat == self._active) and host or self._holder
			for _, card in ipairs(cat._cards or {}) do
				local frame = card.Frame
				if frame and frame.Parent ~= target then
					pcall(function()
						frame.Parent = target
						frame.Visible = true
					end)
				end
			end
		end
		return
	end
	local total = 0
	if self._search ~= "" and self._searchPage then
		total = self:_stackSearch()
	elseif self._active and self._active._page then
		total = self:_stackPage(self._active)
	end
	self.content.CanvasSize = UDim2.fromOffset(0, math.max(total, 1))
end

-- ==========================================================================
-- Debug readout: the measured numbers, on screen, so a screenshot answers it.
-- ==========================================================================

function Window:DebugText()
	local lines = {}
	local cw, ch, canvas = 0, 0, 0
	pcall(function()
		cw = self.content.AbsoluteSize.X
		ch = self.content.AbsoluteSize.Y
		canvas = self.content.AbsoluteCanvasSize.Y
	end)
	table.insert(lines, "content abs: " .. cw .. "x" .. ch .. " canvas: " .. canvas)
	local cat = self._active
	local page = cat and cat._page
	local visible, pw, ph, kids = false, 0, 0, 0
	if page then
		pcall(function()
			visible = page.Visible
			pw = page.AbsoluteSize.X
			ph = page.AbsoluteSize.Y
			kids = #page:GetChildren()
		end)
	end
	table.insert(lines, "page: " .. tostring(cat and cat.Name or "none") .. " visible=" .. tostring(visible)
		.. " abs=" .. pw .. "x" .. ph .. " kids=" .. kids)
	local cards = (cat and cat._cards) or {}
	local first = cards[1]
	local rows, c1w, c1h = 0, 0, 0
	if first then
		pcall(function()
			rows = #first._rows
			c1w = first.Frame.AbsoluteSize.X
			c1h = first.Frame.AbsoluteSize.Y
		end)
	end
	table.insert(lines, "cards in cat: " .. #cards .. " rows in card 1: " .. rows .. " card1 abs: " .. c1w .. "x" .. c1h)
	table.insert(lines, "property errors: " .. #Util.PropertyErrors .. " build errors: " .. tostring(Script and Script.BuildErrors and #Script.BuildErrors or 0))
	local gw, gh = 0, 0
	pcall(function()
		gw = self.gui.AbsoluteSize.X
		gh = self.gui.AbsoluteSize.Y
	end)
	table.insert(lines, "scale: " .. string.format("%.2f", self._scale or 1) .. " mode: " .. tostring(self._mode)
		.. " dpi: " .. gw .. "x" .. gh)
	return table.concat(lines, "\n")
end

function Window:_buildDebug()
	if self.debugBox then
		return
	end
	local box = Util.new("Frame", {
		Name = "DebugReadout",
		BackgroundColor3 = Color3.fromRGB(48, 0, 0),
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 78),
		Visible = false,
		ZIndex = 100,
	}, self.content)
	Util.corner(box, 4)
	Util.stroke(box, Color3.fromRGB(255, 64, 64), 1, 0)
	self.debugLabel = Util.titleLabel(box, {
		Name = "DebugText",
		Text = "",
		TextSize = 10,
		TextColor3 = Color3.fromRGB(255, 80, 80),
		TextWrapped = true,
		Position = UDim2.fromOffset(4, 3),
		Size = UDim2.new(1, -8, 1, -6),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 101,
	})
	self.debugBox = box
end

function Window:RefreshDebug()
	if not self._debugOn or not self.debugBox then
		return
	end
	self:_buildDebug()
	local text = self:DebugText()
	if self.debugLabel then
		pcall(function()
			self.debugLabel.Text = text
		end)
	end
	if not self.outlineBox then
		self.outlineBox = Util.new("Frame", {
			Name = "ContentOutline",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 99,
		}, self.win)
		Util.stroke(self.outlineBox, Color3.fromRGB(255, 0, 0), 2, 0)
	end
	local scale = math.max(self._scale or 1, 0.01)
	pcall(function()
		local ap = self.content.AbsolutePosition
		local as = self.content.AbsoluteSize
		self.outlineBox.Position = UDim2.fromOffset(ap.X / scale, ap.Y / scale)
		self.outlineBox.Size = UDim2.fromOffset(as.X / scale, as.Y / scale)
		self.outlineBox.Visible = true
	end)
	self.debugBox.Visible = self.content ~= nil and self.content.Visible == true
	if self.debugBox then
		self.debugBox.Position = UDim2.fromOffset(0, math.max(self.content.CanvasPosition.Y or 0, 0))
	end
end

function Window:_paintContent(on)
	if not self.content then
		return
	end
	if on and not self._contentLook then
		self._contentLook = {
			color = self.content.BackgroundColor3,
			transparency = self.content.BackgroundTransparency,
			z = self.content.ZIndex,
		}
	end
	if on then
		pcall(function()
			self.content.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
			self.content.BackgroundTransparency = 0.35
			self.content.ZIndex = 90
		end)
		if not self.contentStroke then
			self.contentStroke = Util.stroke(self.content, Color3.fromRGB(255, 0, 0), 2, 0)
		end
		if self.contentStroke and self.contentStroke.Transparency ~= nil then
			self.contentStroke.Transparency = 0
		end
	else
		local look = self._contentLook
		if look then
			-- One property per pcall: a colour the class refuses must not stop
			-- the transparency from coming back.
			if look.color then
				pcall(function()
					self.content.BackgroundColor3 = look.color
				end)
			end
			pcall(function()
				self.content.BackgroundTransparency = look.transparency
			end)
			pcall(function()
				self.content.ZIndex = look.z
			end)
		end
		if self.contentStroke then
			self.contentStroke.Transparency = 1
		end
	end
end

function Window:SetDebugReadout(on)
	self._debugOn = on == true
	self:_paintContent(self._debugOn)
	if self.outlineBox then
		self.outlineBox.Visible = self._debugOn
	end
	if not self._debugOn then
		if self.debugBox then
			self.debugBox.Visible = false
		end
		return
	end
	self:_buildDebug()
	if self.debugBox then
		self.debugBox.Visible = true
	end
	self:RefreshDebug()
	if not self._debugLoop then
		self._debugLoop = true
		task.spawn(function()
			while not self._dead do
				if self._debugOn then
					pcall(function()
						self:RefreshDebug()
					end)
				end
				task.wait(0.5)
			end
			self._debugLoop = false
		end)
	end
end

-- Every category must show at least one card with height. Say it if not.
function Window:CheckTabs()
	self.BlankTabs = {}
	for _, cat in ipairs(self._categories) do
		local active = (cat == self._active)
		local count = 0
		for _, card in ipairs(cat._cards or {}) do
			local frame = card.Frame
			if frame and frame.Parent then
				if not active then
					count = count + 1
				else
					local visible, height = false, 0
					pcall(function()
						visible = frame.Visible ~= false
						height = frame.AbsoluteSize.Y
					end)
					if visible and height > 0 then
						count = count + 1
					end
				end
			end
		end
		if count == 0 then
			table.insert(self.BlankTabs, cat.Name)
			local w, h = 0, 0
			pcall(function()
				w = self.content.AbsoluteSize.X
				h = self.content.AbsoluteSize.Y
			end)
			self:Log("Blank tab: " .. tostring(cat.Name) .. " content abs: " .. w .. "x" .. h, "error")
		end
	end
	if #self.BlankTabs > 0 then
		self:SetDebugReadout(true)
	end
	return self.BlankTabs
end

-- What is really inside the content and the first card, once.
function Window:PageDump()
	local cat = self._active
	if not cat then
		warn("Dump: no active category")
		return "Dump: no active category"
	end
	local cards = cat._cards or {}
	local inContent, inHolder = 0, 0
	for _, card in ipairs(cards) do
		local parent = card.Frame and card.Frame.Parent
		if parent == self.content then
			inContent = inContent + 1
		elseif parent == self._holder then
			inHolder = inHolder + 1
		end
	end
	local lines = {}
	table.insert(lines, "Dump " .. tostring(cat.Name) .. ": cards=" .. #cards
		.. " inContent=" .. inContent .. " inHolder=" .. inHolder)
	local first = cards[1]
	if first and first.Frame then
		local w, h, kids, hasLayout, auto, rows = 0, 0, 0, false, "None", 0
		pcall(function()
			w = first.Frame.AbsoluteSize.X
			h = first.Frame.AbsoluteSize.Y
			kids = #first.Frame:GetChildren()
			rows = #first._rows
			if first.Frame.AutomaticSize == Enum.AutomaticSize.Y then
				auto = "Y"
			end
			for _, child in ipairs(first.Frame:GetChildren()) do
				if child.ClassName == "UIListLayout" then
					hasLayout = true
				end
			end
		end)
		table.insert(lines, string.format("card1 abs=%.0fx%.0f kids=%d layout=%s auto=%s rows=%d",
			w, h, kids, hasLayout and "yes" or "no", auto, rows))
		local row = first._rows[1]
		if row and row.frame then
			local rw, rh = 0, 0
			pcall(function()
				rw = row.frame.AbsoluteSize.X
				rh = row.frame.AbsoluteSize.Y
			end)
			table.insert(lines, string.format("row1 abs=%.0fx%.0f", rw, rh))
		end
	end
	local cw, ch, canvas, contentLayout = 0, 0, 0, false
	pcall(function()
		cw = self.content.AbsoluteSize.X
		ch = self.content.AbsoluteSize.Y
		canvas = self.content.AbsoluteCanvasSize.Y
		for _, child in ipairs(self.content:GetChildren()) do
			if child.ClassName == "UIListLayout" then
				contentLayout = true
			end
		end
	end)
	table.insert(lines, string.format("content abs=%.0fx%.0f canvas=%.0f layout=%s",
		cw, ch, canvas, contentLayout and "yes" or "no"))
	for _, line in ipairs(lines) do
		warn(line)
	end
	return table.concat(lines, "\n")
end

-- No other code may set a property by name outside Util.setProps.
function Window:CheckRootText()
	if not self.root then
		return false
	end
	local ok = pcall(function()
		return self.root.Text
	end)
	if not ok then
		warn("FIAS root has no Text property, nothing set it")
	end
	return ok
end

-- ==========================================================================
-- StarterGui notifications: the numbers survive a broken UI.
-- ==========================================================================

function Window:CategoryCountText()
	local parts = {}
	for _, cat in ipairs(self._categories) do
		local n = 0
		for _, card in ipairs(cat._cards or {}) do
			if card.Frame and card.Frame.Parent then
				n = n + 1
			end
		end
		table.insert(parts, tostring(cat.Name) .. " " .. n)
	end
	return table.concat(parts, ", ")
end

function Window:ReportLines()
	local lines = {}
	table.insert(lines, self:CategoryCountText())
	local cw, ch = self:ContentRect()
	local pw, ph = 0, 0
	local page = self._active and self._active._page
	if page then
		pcall(function()
			pw = page.AbsoluteSize.X
			ph = page.AbsoluteSize.Y
		end)
	end
	table.insert(lines, string.format("content %.0fx%.0f page %.0fx%.0f scale %.2f", cw, ch, pw, ph, self._scale or 1))
	local blank = self.BlankTabs or {}
	if #blank > 0 then
		table.insert(lines, "blank: " .. table.concat(blank, ", "))
	end
	return lines
end

function Window:PushDiagnostics(extra)
	local lines = self:ReportLines()
	for _, line in ipairs(extra or {}) do
		if #lines >= 4 then
			break
		end
		table.insert(lines, tostring(line))
	end
	for _, line in ipairs(lines) do
		warn("FIAS diagnostics: " .. line)
	end
	local sender = self.NotifySender
	if sender then
		for _, line in ipairs(lines) do
			pcall(sender, "FIAS diagnostics", tostring(line), 15)
		end
		return lines
	end
	local gui = self._starterGui
	if not gui then
		pcall(function()
			gui = game:GetService("StarterGui")
			self._starterGui = gui
		end)
	end
	if not gui then
		return lines
	end
	task.spawn(function()
		for _, line in ipairs(lines) do
			for attempt = 1, 10 do
				local ok = pcall(function()
					gui:SetCore("SendNotification", {
						Title = "FIAS diagnostics",
						Text = tostring(line),
						Duration = 15,
					})
				end)
				if ok then
					break
				end
				if attempt < 10 then
					task.wait(0.5)
				end
			end
		end
	end)
	return lines
end

function Window:_scrollToTop()
	if self.content then
		self.content.CanvasPosition = Vector2.new(0, 0)
	end
end

-- ==========================================================================
-- Cards
-- ==========================================================================

local Card = {}
Card.__index = Card

function Card.new(category, opts)
	opts = opts or {}
	local self = setmetatable({}, Card)
	self._cat = category
	self._win = category._win
	self.Title = tostring(opts.Title or "")
	self.Desc = opts.Desc and tostring(opts.Desc) or nil
	self._rows = {}
	self._h = 0

	self.Frame = Util.new("Frame", {
		Name = "Card_" .. (self.Title ~= "" and self.Title or "Untitled"),
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -Metrics.PAD * 2, 0, 40),
		ZIndex = 5,
	}, self._win._auto and self._win._holder or category._page)
	Util.corner(self.Frame, 10)
	Util.stroke(self.Frame, Theme.Line, 1, 0.94)
	if self._win._auto then
		self._auto = true
		self.Frame.AutomaticSize = Enum.AutomaticSize.Y
		self.Frame.Size = UDim2.new(1, 0, 0, 0)
		self.Frame.LayoutOrder = #category._cards + 1
		Util.new("UIListLayout", {
			Name = "AutoList",
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Top,
		}, self.Frame)
		Util.new("UIPadding", {
			Name = "AutoPad",
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
		}, self.Frame)
	end

	if self.Title ~= "" then
		self._titleLabel = Util.titleLabel(self.Frame, {
			Name = "CardTitle",
			Text = self.Title,
			Font = Theme.FontBold,
			TextSize = 13,
			Position = UDim2.fromOffset(12, 11),
			Size = UDim2.new(1, -24, 0, 16),
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 6,
		})
	end
	if self.Desc then
		self._descLabel = Util.titleLabel(self.Frame, {
			Name = "CardDesc",
			Text = self.Desc,
			TextSize = 10,
			TextColor3 = Theme.Muted,
			Position = UDim2.fromOffset(12, 28),
			Size = UDim2.new(1, -24, 0, 14),
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 6,
		})
	end
	table.insert(category._cards, self)
	category._cardByCard = category._cardByCard or {}
	category._cardByCard[self] = true
	self:_relayout()
	return self
end

local function rowIsMarked(frame)
	local marked = false
	pcall(function()
		marked = frame:GetAttribute("FIAS_RowAdded") == true
	end)
	return marked
end

local function markRow(frame)
	pcall(function()
		frame:SetAttribute("FIAS_RowAdded", true)
	end)
end

function Card:_addRow(frame, height)
	if rowIsMarked(frame) then
		return
	end
	markRow(frame)
	table.insert(self._rows, { frame = frame, h = height })
	if not self._auto then
		self:_relayout()
	end
end

function Card:_relayout()
	if self._auto then
		return
	end
	local y = Metrics.CARD_PAD
	if self._titleLabel then
		y = y + 18
	end
	if self._descLabel then
		y = y + 15
	end
	if self._titleLabel or self._descLabel then
		y = y + 8
	end
	local touch = 0
	if self._win._phone then
		-- Portrait rows stay 44 px on screen, landscape rows 34 px.
		local basis = (self._win._mode == "landscape") and 34 or 44
		touch = basis / math.max(self._win._scale or 1, 0.01)
	end
	for _, row in ipairs(self._rows) do
		local h = math.max(row.h, touch)
		row.frame.Position = UDim2.fromOffset(Metrics.CARD_PAD, y)
		row.frame.Size = UDim2.new(1, -Metrics.CARD_PAD * 2, 0, h)
		y = y + h + Metrics.ROW_GAP
	end
	y = y + Metrics.CARD_PAD - Metrics.ROW_GAP
	self._h = math.max(y, 44)
	self.Frame.Size = UDim2.new(1, -Metrics.PAD * 2, 0, self._h)
	self._win:_stackActivePage()
end

function Card:_addWidget(el)
	if el.Frame and not rowIsMarked(el.Frame) then
		local height = tonumber(el.RowHeight) or el.Frame.Size.Y.Offset
		markRow(el.Frame)
		table.insert(self._rows, { frame = el.Frame, h = math.max(height, 1) })
		self:_relayout()
	end
	el._default = Util.copy(el.Value)
	el._hasDefault = true
	self._search = (self._search or "") .. " " .. tostring(el._search or "")
	table.insert(self._win._widgets, el)
	if el.Flag and el.Flag ~= "" then
		self._win._flagMap = self._win._flagMap or {}
		self._win._flagMap[el.Flag] = el
		self._win.flags[el.Flag] = el.Value
	end
	return el
end

function Card:_matches(query)
	local hay = string.lower(tostring(self.Title or "") .. " " .. tostring(self.Desc or "") .. " " .. tostring(self._search or ""))
	return string.find(hay, query, 1, true) ~= nil
end

function Card:_row(height)
	local row = Util.new("TextButton", {
		Name = "Row",
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -Metrics.CARD_PAD * 2, 0, height),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 6,
	}, self.Frame)
	if self._auto then
		row.Size = UDim2.new(1, 0, 0, height)
		row.LayoutOrder = #self._rows + 1
	end
	row.Position = UDim2.fromOffset(Metrics.CARD_PAD, 0)
	return row
end

function Card:_rowLabel(row, opts, y, color, size, bold)
	local height = opts.Desc and 18 or 16
	return Util.titleLabel(row, {
		Name = "RowTitle",
		Text = tostring(opts.Name or ""),
		Font = bold and Theme.FontBold or Theme.FontMed,
		TextSize = size or 12,
		TextColor3 = color or Theme.Text,
		Position = UDim2.fromOffset(0, y or 0),
		Size = UDim2.new(1, -120, 0, height),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 7,
	})
end

function Card:_rowDesc(row, opts, y)
	if not opts.Desc then
		return nil
	end
	return Util.titleLabel(row, {
		Name = "RowDesc",
		Text = tostring(opts.Desc),
		TextSize = 10,
		TextColor3 = Theme.Muted,
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, -120, 0, 13),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 7,
	})
end

-- ==========================================================================
-- Plain widgets: Label, Divider, Section, Button
-- ==========================================================================

function Card:Label(opts)
	opts = opts or {}
	local height = tonumber(opts.Height) or Metrics.LABEL
	local row = self:_row(height)
	row.BackgroundTransparency = 1
	row.Active = false
	Util.titleLabel(row, {
		Name = "Label",
		Text = tostring(opts.Text or opts.Name or ""),
		TextSize = tonumber(opts.Size) or 11,
		TextColor3 = opts.Color or Theme.Sub,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Center,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 1, 0),
		ZIndex = 7,
	})
	self:_addRow(row, height)
	self._search = (self._search or "") .. " " .. tostring(opts.Text or opts.Name or "")
	return {
		Kind = "Label",
		Frame = row,
		Flag = opts.Flag,
		Value = opts.Text,
		_search = tostring(opts.Text or opts.Name or ""),
	}
end

function Card:Divider()
	local row = self:_row(Metrics.DIVIDER)
	row.BackgroundTransparency = 1
	row.Active = false
	Util.new("Frame", {
		Name = "Rule",
		BackgroundColor3 = Theme.Line,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.new(1, 0, 0, 1),
		ZIndex = 7,
	}, row)
	self:_addRow(row, Metrics.DIVIDER)
	local el = { Kind = "Divider", Frame = row, _search = "" }
	return el
end

function Card:Section(opts)
	opts = opts or {}
	local row = self:_row(Metrics.SECTION)
	row.BackgroundTransparency = 1
	row.Active = false
	Util.new("Frame", {
		Name = "SectionBar",
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0.5, -6),
		Size = UDim2.fromOffset(2, 12),
		ZIndex = 7,
	}, row)
	Util.titleLabel(row, {
		Name = "SectionTitle",
		Text = string.upper(tostring(opts.Text or opts.Name or "")),
		Font = Theme.FontBold,
		TextSize = 10,
		TextColor3 = Theme.Sub,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -10, 1, 0),
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 7,
	})
	self:_addRow(row, Metrics.SECTION)
	self._search = (self._search or "") .. " " .. tostring(opts.Text or opts.Name or "")
	return {
		Kind = "Section",
		Frame = row,
		_search = tostring(opts.Text or opts.Name or ""),
	}
end

function Card:Button(opts)
	opts = opts or {}
	local row = self:_row(Metrics.BUTTON)
	row.BackgroundTransparency = opts.Primary and 0 or 0.15
	row.BackgroundColor3 = opts.Primary and Theme.Accent or Theme.Raised
	Util.corner(row, 8)
	if opts.Icon then
		Icons.draw(row, opts.Icon, 14, opts.Primary and Theme.White or Theme.Sub).Position = UDim2.fromOffset(12, (Metrics.BUTTON - 14) / 2)
	end
	Util.titleLabel(row, {
		Name = "ButtonLabel",
		Text = tostring(opts.Name or opts.Text or "Button"),
		Font = Theme.FontMed,
		TextSize = 12,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(opts.Icon and 30 or 0, 0),
		Size = UDim2.new(1, opts.Icon and -34 or 0, 1, 0),
		ZIndex = 7,
	})
	row.MouseEnter:Connect(function()
		if not self._win._dead then
			Util.tween(row, { BackgroundTransparency = opts.Primary and 0.12 or 0.02 }, 0.12)
		end
	end)
	row.MouseLeave:Connect(function()
		if not self._win._dead then
			Util.tween(row, { BackgroundTransparency = opts.Primary and 0 or 0.15 }, 0.12)
		end
	end)
	row.MouseButton1Click:Connect(function()
		if self._win._dead then
			return
		end
		Util.ripple(row, opts.Primary and Theme.White or Theme.Accent)
		if type(opts.Callback) == "function" then
			local ok, err = pcall(opts.Callback)
			if not ok then
				warnErr("Button " .. tostring(opts.Name), err)
				self._win:Notify({ Title = "Error", Content = tostring(err), Type = "error" })
			end
		end
	end)
	self:_addRow(row, Metrics.BUTTON)
	self._search = (self._search or "") .. " " .. tostring(opts.Name or "") .. " " .. tostring(opts.Desc or "")
	return {
		Kind = "Button",
		Frame = row,
		Flag = opts.Flag,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
end

-- ==========================================================================
-- Toggle
-- ==========================================================================

local function buildSwitch(parent, width, height, accent)
	local track = Util.new("Frame", {
		Name = "Switch",
		BackgroundColor3 = Theme.Raised,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(width, height),
		ZIndex = 7,
	}, parent)
	Util.corner(track, height / 2)
	local knob = Util.new("Frame", {
		Name = "Knob",
		BackgroundColor3 = Theme.Sub,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.fromOffset(height - 4, height - 4),
		ZIndex = 8,
	}, track)
	Util.corner(knob, height / 2)
	return {
		track = track,
		knob = knob,
		width = width,
		height = height,
		on = false,
		accent = accent or Theme.Accent,
	}
end

local function paintSwitch(sw, on, animate)
	sw.on = on
	local color = on and sw.accent or Theme.Raised
	local knobColor = on and Theme.White or Theme.Sub
	local x = on and (sw.width - sw.height + 2) or 2
	if animate then
		Util.tween(sw.track, { BackgroundColor3 = color }, 0.14)
		Util.tween(sw.knob, { BackgroundColor3 = knobColor, Position = UDim2.fromOffset(x, 2) }, 0.14, Enum.EasingStyle.Quart)
	else
		sw.track.BackgroundColor3 = color
		sw.knob.BackgroundColor3 = knobColor
		sw.knob.Position = UDim2.fromOffset(x, 2)
	end
end

function Card:Toggle(opts)
	opts = opts or {}
	local win = self._win
	local row = self:_row(Metrics.ROW)
	local hasDesc = opts.Desc ~= nil
	local labelY = hasDesc and 5 or 0
	local nameLabel = self:_rowLabel(row, opts, labelY, Theme.Text, 12, false)
	self:_rowDesc(row, opts, 23)

	local sw = buildSwitch(row, 38, 20, opts.Color)
	local value = opts.Default == true
	local flag = opts.Flag
	local el = {
		Kind = "Toggle",
		Frame = row,
		Flag = flag,
		Value = value,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
	self:_addWidget(el)

	local chip = nil
	if opts.Keybind then
		chip = Util.new("TextButton", {
			Name = "BindChip",
			BackgroundColor3 = Theme.Sunken,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -44, 0.5, 0),
			Size = UDim2.fromOffset(34, 18),
			Text = tostring(opts.Keybind.Name or opts.Keybind),
			TextColor3 = Theme.Sub,
			TextSize = 9,
			Font = Theme.FontMed,
			AutoButtonColor = false,
			ZIndex = 8,
		}, row)
		Util.corner(chip, 5)
		Util.stroke(chip, Theme.Line, 1, 0.9)
		local key = opts.Keybind
		chip.MouseButton1Click:Connect(function()
			if win._dead then
				return
			end
			self:_bindChip(chip, key, function(newKey)
				key = newKey
			end)
		end)
		nameLabel.Size = UDim2.new(1, -172, 0, 16)
	end

	local function apply(newValue, silent, animate)
		newValue = newValue and true or false
		value = newValue
		el.Value = value
		if flag then
			win.flags[flag] = value
		end
		paintSwitch(sw, value, animate ~= false)
		if not silent and type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, value)
			if not ok then
				warnErr("Toggle " .. tostring(opts.Name), err)
			end
		end
	end

	el.Set = Util.setter(el, function(newValue, silent)
		apply(newValue, silent, true)
	end)
	el.Get = function()
		return value
	end
	paintSwitch(sw, value, false)

	row.MouseButton1Click:Connect(function()
		if win._dead then
			return
		end
		apply(not value, false, true)
	end)

	return el
end

-- ==========================================================================
-- Feature row: one compact line, for long lists
-- ==========================================================================

function Card:FeatureRow(opts)
	opts = opts or {}
	local win = self._win
	local row = self:_row(Metrics.FEATURE)
	row.BackgroundColor3 = Theme.Raised
	row.BackgroundTransparency = 0.55
	Util.corner(row, 8)
	Util.titleLabel(row, {
		Name = "FeatureName",
		Text = tostring(opts.Name or ""),
		Font = Theme.FontMed,
		TextSize = 11,
		TextColor3 = Theme.Text,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -80, 1, 0),
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 7,
	})
	local sw = buildSwitch(row, 30, 16, opts.Color)
	sw.track.Position = UDim2.new(1, -10, 0.5, 0)
	local value = opts.Default == true
	local flag = opts.Flag
	local el = {
		Kind = "Feature",
		Frame = row,
		Flag = flag,
		Value = value,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
	self:_addWidget(el)

	local function apply(newValue, silent)
		newValue = newValue and true or false
		value = newValue
		el.Value = value
		if flag then
			win.flags[flag] = value
		end
		paintSwitch(sw, value, true)
		if not silent and type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, value)
			if not ok then
				warnErr("Feature " .. tostring(opts.Name), err)
			end
		end
	end

	el.Set = Util.setter(el, function(newValue, silent)
		apply(newValue, silent)
	end)
	el.Get = function()
		return value
	end
	paintSwitch(sw, value, false)

	row.MouseButton1Click:Connect(function()
		if win._dead then
			return
		end
		apply(not value, false)
	end)

	return el
end

-- ==========================================================================
-- Toast notifications and the console
-- ==========================================================================

local TOAST_COLORS = {
	info = Theme.Info,
	success = Theme.Success,
	warn = Theme.Warn,
	error = Theme.Error,
}

function Window:_stackToasts()
	local y = 0
	for i = #self._toasts, 1, -1 do
		local toast = self._toasts[i]
		if toast and toast.Parent then
			toast.Position = UDim2.new(1, 0, 1, -y)
			y = y + 60
		end
	end
end

function Window:Notify(opts)
	if self._dead or not self.toastHost then
		return nil
	end
	if type(opts) == "string" then
		opts = { Title = "Notice", Content = opts }
	end
	opts = opts or {}
	local kind = string.lower(tostring(opts.Type or "info"))
	local color = TOAST_COLORS[kind] or Theme.Info
	local duration = tonumber(opts.Duration) or 3

	local toast = Util.new("Frame", {
		Name = "Toast",
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 24, 1, 0),
		Size = UDim2.fromOffset(250, 54),
		ZIndex = 51,
	}, self.toastHost)
	Util.corner(toast, 8)
	Util.stroke(toast, Theme.Line, 1, 0.85)
	local bar = Util.new("Frame", {
		Name = "Accent",
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 10),
		Size = UDim2.fromOffset(3, 34),
		ZIndex = 52,
	}, toast)
	bar.BorderSizePixel = 0
	Util.titleLabel(toast, {
		Name = "ToastTitle",
		Text = tostring(opts.Title or kind),
		Font = Theme.FontBold,
		TextSize = 11,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -20, 0, 14),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 52,
	})
	Util.titleLabel(toast, {
		Name = "ToastBody",
		Text = tostring(opts.Content or ""),
		TextSize = 10,
		TextColor3 = Theme.Sub,
		TextWrapped = true,
		Position = UDim2.fromOffset(12, 23),
		Size = UDim2.new(1, -20, 0, 26),
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 52,
	})

	table.insert(self._toasts, toast)
	if #self._toasts > 4 then
		local old = table.remove(self._toasts, 1)
		if old then
			old:Destroy()
		end
	end
	self:_stackToasts()

	Util.tween(toast, { BackgroundTransparency = 0.05, Position = UDim2.new(1, 0, 1, -(#self._toasts - 1) * 60) }, 0.22, Enum.EasingStyle.Quart)
	Util.tween(bar, { BackgroundColor3 = color }, 0.2)

	task.delay(duration, function()
		if self._dead or not toast.Parent then
			return
		end
		Util.tween(toast, { BackgroundTransparency = 1, Position = UDim2.new(1, 24, 1, toast.Position.Y.Offset) }, 0.25)
		task.delay(0.28, function()
			for i, item in ipairs(self._toasts) do
				if item == toast then
					table.remove(self._toasts, i)
					break
				end
			end
			pcall(function()
				toast:Destroy()
			end)
			self:_stackToasts()
		end)
	end)
	return toast
end

function Window:_scrollConsole()
	if not self.consoleList then
		return
	end
	pcall(function()
		self.consoleList.CanvasPosition = Vector2.new(0, math.max(0, #self._logLines * CONSOLE_LINE - self.consoleList.AbsoluteSize.Y))
	end)
end

function Window:Log(text, level)
	if self._dead then
		return
	end
	if type(level) ~= "string" then
		level = "info"
	end
	level = string.lower(level)
	local line = { text = "[" .. os.date("%H:%M:%S") .. "] " .. tostring(text), level = level }
	if not self.consoleList then
		-- The console is not made yet: hold the line, do not drop it.
		self._pendingLogs = self._pendingLogs or {}
		table.insert(self._pendingLogs, line)
		while #self._pendingLogs > 200 do
			table.remove(self._pendingLogs, 1)
		end
		return
	end
	self:_appendLog(line)
end

function Window:_appendLog(line)
	table.insert(self._logLines, line)
	while #self._logLines > 200 do
		local removed = table.remove(self._logLines, 1)
		if removed and removed.label then
			pcall(function()
				removed.label:Destroy()
			end)
		end
	end

	if self.consoleList then
		local label = Util.titleLabel(self.consoleList, {
			Name = "LogLine",
			Text = line.text,
			TextSize = 11,
			TextColor3 = TOAST_COLORS[line.level] or Theme.Sub,
			Position = UDim2.fromOffset(6, (#self._logLines - 1) * CONSOLE_LINE),
			Size = UDim2.new(1, -12, 0, CONSOLE_LINE),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 42,
		})
		line.label = label
		for index, entry in ipairs(self._logLines) do
			if entry.label then
				entry.label.Position = UDim2.fromOffset(6, (index - 1) * CONSOLE_LINE)
			end
		end
		self.consoleList.CanvasSize = UDim2.fromOffset(0, #self._logLines * CONSOLE_LINE + 8)
	end
	self:_scrollConsole()
end

function Window:_flushLogs()
	if not self.consoleList then
		return
	end
	local pending = self._pendingLogs
	self._pendingLogs = {}
	for _, line in ipairs(pending or {}) do
		self:_appendLog(line)
	end
end

function Window:ConsoleText()
	local entries = {}
	for _, entry in ipairs(self._logLines) do
		table.insert(entries, entry.text)
	end
	for _, entry in ipairs(self._pendingLogs or {}) do
		table.insert(entries, entry.text)
	end
	local lines = {}
	if self.consoleHeader and self.consoleHeader ~= "" then
		table.insert(lines, self.consoleHeader)
	end
	-- Same 200 line cap as the panel.
	local keep = 200 - #lines
	local first = math.max(1, #entries - keep + 1)
	for index = first, #entries do
		table.insert(lines, entries[index])
	end
	return table.concat(lines, "\n")
end

-- Copy in order, inside pcall, and say which one worked.
function Window:CopyConsole()
	if self._debugOn then
		for line in string.gmatch(self:DebugText() .. "\n", "([^\n]*)\n") do
			self:Log("Debug: " .. line, "info")
		end
	end
	local text = self:ConsoleText()
	local count = 1
	for _ in string.gmatch(text, "\n") do
		count = count + 1
	end
	local names = { "setclipboard", "writeclipboard", "toclipboard", "Clipboard.set" }
	local calls = {
		function(value)
			return setclipboard(value)
		end,
		function(value)
			return writeclipboard(value)
		end,
		function(value)
			return toclipboard(value)
		end,
		function(value)
			return Clipboard.set(Clipboard, value)
		end,
	}
	for index, fn in ipairs(calls) do
		if pcall(fn, text) then
			self.lastCopyMethod = names[index]
			return true, "Console copied (" .. count .. " lines)", names[index]
		end
	end
	self.lastCopyMethod = nil
	return false, "Clipboard is not available in this executor", nil
end

-- Fallback for no clipboard: a box the user can long press and select.
function Window:ShowConsoleSelection()
	if not self.console then
		return nil
	end
	if self.selectOverlay then
		self.selectOverlay.Visible = true
		return self.selectOverlay
	end
	local overlay = Util.new("Frame", {
		Name = "ConsoleSelectOverlay",
		BackgroundColor3 = Theme.Base,
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 60,
	}, self.console)
	Util.corner(overlay, 10)
	Util.titleLabel(overlay, {
		Name = "SelectHint",
		Text = "Long press the text, then use the phone menu",
		TextSize = 11,
		TextColor3 = Theme.Sub,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -120, 0, 18),
		ZIndex = 61,
	})
	local close = Util.new("TextButton", {
		Name = "SelectClose",
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -44, 0, 4),
		Size = UDim2.fromOffset(40, 40),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 62,
	}, overlay)
	Util.corner(close, 6)
	Icons.draw(close, "close", 16, Theme.Sub).Position = UDim2.fromOffset(12, 12)
	close.MouseButton1Click:Connect(function()
		if not self._dead then
			if self.selectOverlay then
				self.selectOverlay.Visible = false
			end
		end
	end)
	local box = Util.new("TextBox", {
		Name = "ConsoleSelectBox",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(10, 30),
		Size = UDim2.new(1, -20, 1, -40),
		ClearTextOnFocus = false,
		TextEditable = true,
		TextWrapped = false,
		MultiLine = true,
		Text = self:ConsoleText(),
		TextSize = 11,
		Font = Theme.Font,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 61,
	}, overlay)
	self.selectOverlay = overlay
	self.selectBox = box
	return overlay
end

function Window:ClearConsole()
	self._logLines = {}
	self._pendingLogs = {}
	if self.consoleList then
		for _, child in ipairs(self.consoleList:GetChildren()) do
			pcall(function()
				child:Destroy()
			end)
		end
		self.consoleList.CanvasSize = UDim2.fromOffset(0, 0)
	end
end

-- ==========================================================================
-- Unload confirmation
-- ==========================================================================

function Window:_confirmUnload()
	if self._dead or self._confirm then
		return
	end
	local overlay = Util.new("TextButton", {
		Name = "Confirm",
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		AutoButtonColor = false,
		Active = true,
		ZIndex = 60,
	}, self.win)
	self._confirm = overlay

	local dialog = Util.new("Frame", {
		Name = "Dialog",
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(300, 132),
		ZIndex = 61,
	}, overlay)
	Util.corner(dialog, 10)
	Util.stroke(dialog, Theme.Line, 1, 0.85)

	Util.titleLabel(dialog, {
		Name = "Title",
		Text = "Unload script?",
		Font = Theme.FontBold,
		TextSize = 14,
		Position = UDim2.fromOffset(16, 16),
		Size = UDim2.new(1, -32, 0, 18),
		ZIndex = 62,
	})
	Util.titleLabel(dialog, {
		Name = "Body",
		Text = "The window closes and every callback stops.",
		TextSize = 11,
		TextColor3 = Theme.Sub,
		Position = UDim2.fromOffset(16, 40),
		Size = UDim2.new(1, -32, 0, 30),
		TextWrapped = true,
		ZIndex = 62,
	})

	local function closeDialog()
		if self._confirm then
			self._confirm:Destroy()
			self._confirm = nil
		end
	end

	local cancel = Util.new("TextButton", {
		Name = "Cancel",
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -196, 1, -48),
		Size = UDim2.fromOffset(84, 32),
		Text = "Cancel",
		TextColor3 = Theme.Text,
		TextSize = 12,
		Font = Theme.FontMed,
		AutoButtonColor = false,
		ZIndex = 62,
	}, dialog)
	Util.corner(cancel, 7)
	cancel.MouseButton1Click:Connect(function()
		if not self._dead then
			closeDialog()
		end
	end)

	local unload = Util.new("TextButton", {
		Name = "Unload",
		BackgroundColor3 = Theme.Error,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -104, 1, -48),
		Size = UDim2.fromOffset(88, 32),
		Text = "Unload",
		TextColor3 = Theme.White,
		TextSize = 12,
		Font = Theme.FontMed,
		AutoButtonColor = false,
		ZIndex = 62,
	}, dialog)
	Util.corner(unload, 7)
	unload.MouseButton1Click:Connect(function()
		if self._dead then
			return
		end
		closeDialog()
		self:_shutdown()
	end)
end
-- ==========================================================================
-- Keybind chip helper (used by toggles and the Keybind widget)
-- ==========================================================================

function Card:_bindChip(chip, current, onBound)
	local win = self._win
	if win._bindStop then
		win._bindStop()
	end
	win._binding = true
	chip.Text = "Press..."
	chip.TextColor3 = Theme.Accent
	local conn = nil
	local finished = false

	local function updateText()
		if current == nil then
			chip.Text = "None"
		else
			chip.Text = tostring(current.Name or current)
		end
		chip.TextColor3 = Theme.Sub
	end

	local function stop()
		if finished then
			return
		end
		finished = true
		if conn then
			conn:Disconnect()
			conn = nil
		end
		win._binding = false
		if win._bindStop == stop then
			win._bindStop = nil
		end
		updateText()
	end
	win._bindStop = stop

	conn = UIS.InputBegan:Connect(function(input)
		if win._dead then
			stop()
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Keyboard then
			local key = input.KeyCode
			if key == Enum.KeyCode.Escape then
				stop()
				return
			end
			if key == Enum.KeyCode.Backspace or key == Enum.KeyCode.Delete then
				current = nil
				if onBound then
					onBound(nil)
				end
				stop()
				return
			end
			current = key
			if onBound then
				onBound(key)
			end
			stop()
		elseif kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.MouseButton2 or kind == Enum.UserInputType.MouseButton3 then
			current = kind
			if onBound then
				onBound(kind)
			end
			stop()
		end
	end)

	task.delay(5, function()
		if not finished then
			stop()
		end
	end)
end

-- ==========================================================================
-- Keybind widget
-- ==========================================================================

function Card:Keybind(opts)
	opts = opts or {}
	local win = self._win
	local row = self:_row(Metrics.ROW)
	self:_rowLabel(row, opts, opts.Desc and 5 or 0, Theme.Text, 12, false)
	self:_rowDesc(row, opts, 23)

	local key = opts.Default
	local flag = opts.Flag
	local el = {
		Kind = "Keybind",
		Frame = row,
		Flag = flag,
		Value = key,
		Key = key,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
	self:_addWidget(el)

	local button = Util.new("TextButton", {
		Name = "BindButton",
		BackgroundColor3 = Theme.Sunken,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(96, 26),
		Text = key and tostring(key.Name) or "None",
		TextColor3 = key and Theme.Text or Theme.Muted,
		TextSize = 11,
		Font = Theme.FontMed,
		AutoButtonColor = false,
		ZIndex = 8,
	}, row)
	Util.corner(button, 6)
	Util.stroke(button, Theme.Line, 1, 0.9)

	local function update()
		button.Text = key and tostring(key.Name) or "None"
		button.TextColor3 = key and Theme.Text or Theme.Muted
		el.Value = key
		el.Key = key
		if flag then
			win.flags[flag] = key
		end
	end

	local function apply(newKey, silent)
		key = newKey
		update()
		if not silent and type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, key)
			if not ok then
				warnErr("Keybind " .. tostring(opts.Name), err)
			end
		end
	end

	el.Set = Util.setter(el, function(newKey, silent)
		apply(newKey, silent)
	end)
	el.Get = function()
		return key
	end

	button.MouseButton1Click:Connect(function()
		if win._dead then
			return
		end
		self:_bindChip(button, key, function(newKey)
			apply(newKey, false)
		end)
	end)

	win._keybinds = win._keybinds or {}
	table.insert(win._keybinds, {
		Name = opts.Name,
		Get = function()
			return key
		end,
		Element = el,
		OnPressed = opts.OnPressed,
	})
	update()
	return el
end

-- ==========================================================================
-- Slider
-- ==========================================================================

function Card:Slider(opts)
	opts = opts or {}
	local win = self._win
	local min = tonumber(opts.Min) or 0
	local max = tonumber(opts.Max) or 100
	if max < min then
		min, max = max, min
	end
	local step = tonumber(opts.Step) or 1
	if step <= 0 then
		step = 1
	end
	local decimals = tonumber(opts.Decimals)
	if decimals == nil then
		decimals = step < 1 and 2 or 0
	end
	local suffix = opts.Suffix and tostring(opts.Suffix) or ""
	local row = self:_row(Metrics.ROW + 4)
	local labelY = opts.Desc and 5 or 4
	self:_rowLabel(row, opts, labelY, Theme.Text, 12, false)
	self:_rowDesc(row, opts, 23)

	local valueBox = Util.new("TextBox", {
		Name = "ValueBox",
		BackgroundColor3 = Theme.Sunken,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 2),
		Size = UDim2.fromOffset(64, 22),
		Text = "0",
		TextColor3 = Theme.Text,
		TextSize = 10,
		Font = Theme.FontMed,
		TextXAlignment = Enum.TextXAlignment.Center,
		ClearTextOnFocus = false,
		ZIndex = 8,
	}, row)
	Util.corner(valueBox, 5)
	Util.stroke(valueBox, Theme.Line, 1, 0.9)

	local track = Util.new("Frame", {
		Name = "Track",
		BackgroundColor3 = Theme.Sunken,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -8),
		Size = UDim2.new(1, 0, 0, 4),
		ZIndex = 7,
	}, row)
	Util.corner(track, 2)
	local fill = Util.new("Frame", {
		Name = "Fill",
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
		ZIndex = 8,
	}, track)
	Util.corner(fill, 2)
	local knob = Util.new("Frame", {
		Name = "Knob",
		BackgroundColor3 = Theme.White,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		ZIndex = 9,
	}, track)
	Util.corner(knob, 6)

	local value = tonumber(opts.Default) or min
	local flag = opts.Flag
	local el = {
		Kind = "Slider",
		Frame = row,
		Flag = flag,
		Value = value,
		Min = min,
		Max = max,
		Step = step,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
	self:_addWidget(el)

	local function quantize(raw)
		local q = min + math.floor((raw - min) / step + 0.5) * step
		if q < min then
			q = min
		elseif q > max then
			q = max
		end
		-- Remove floating point dust such as 0.30000000000000004.
		local power = 10 ^ math.max(decimals, 3)
		return math.floor(q * power + 0.5) / power
	end

	local function format()
		return string.format("%." .. tostring(decimals) .. "f", value) .. suffix
	end

	local function paint()
		local span = max - min
		local alpha = 0
		if span > 0 then
			alpha = (value - min) / span
		end
		alpha = Util.clamp(alpha, 0, 1)
		fill.Size = UDim2.fromScale(alpha, 1)
		knob.Position = UDim2.new(alpha, 0, 0.5, 0)
	end

	local function apply(raw, silent, animate)
		value = quantize(raw)
		el.Value = value
		if flag then
			win.flags[flag] = value
		end
		valueBox.Text = format()
		if animate then
			Util.tween(fill, { Size = UDim2.fromScale((value - min) / math.max(max - min, 0.0001), 1) }, 0.08)
			Util.tween(knob, { Position = UDim2.new((value - min) / math.max(max - min, 0.0001), 0, 0.5, 0) }, 0.08)
		else
			paint()
		end
		if not silent and type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, value)
			if not ok then
				warnErr("Slider " .. tostring(opts.Name), err)
			end
		end
	end

	el.Set = Util.setter(el, function(raw, silent)
		apply(raw, silent, true)
	end)
	el.Get = function()
		return value
	end
	apply(value, true, false)

	local updatingText = false
	valueBox.FocusLost:Connect(function()
		if win._dead or updatingText then
			return
		end
		local parsed = tonumber(valueBox.Text)
		if parsed then
			apply(parsed, false, true)
		else
			valueBox.Text = format()
		end
	end)
	valueBox:GetPropertyChangedSignal("Text"):Connect(function()
		if updatingText or win._dead then
			return
		end
		local parsed = tonumber(valueBox.Text)
		if parsed then
			value = quantize(parsed)
			el.Value = value
			if flag then
				win.flags[flag] = value
			end
			paint()
			if type(opts.Changed) == "function" then
				pcall(opts.Changed, value)
			end
		end
	end)

	local dragging = false
	local function setFromInput(input)
		local ok, absX = pcall(function()
			return track.AbsolutePosition.X
		end)
		local ok2, width = pcall(function()
			return track.AbsoluteSize.X
		end)
		if not ok or not ok2 or not width or width <= 0 then
			return
		end
		local alpha = Util.clamp((input.Position.X - absX) / width, 0, 1)
		apply(min + alpha * (max - min), false, false)
	end

	track.InputBegan:Connect(function(input)
		if win._dead then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			dragging = true
			setFromInput(input)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if win._dead or not dragging then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.Touch then
			setFromInput(input)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	return el
end

-- ==========================================================================
-- Textbox
-- ==========================================================================

function Card:Textbox(opts)
	opts = opts or {}
	local win = self._win
	local row = self:_row(Metrics.ROW)
	self:_rowLabel(row, opts, opts.Desc and 5 or 0, Theme.Text, 12, false)
	self:_rowDesc(row, opts, 23)

	local numeric = opts.Numeric == true
	local box = Util.new("TextBox", {
		Name = "Input",
		BackgroundColor3 = Theme.Sunken,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(170, 26),
		Text = "",
		PlaceholderText = tostring(opts.Placeholder or ""),
		PlaceholderColor3 = Theme.Muted,
		TextColor3 = Theme.Text,
		TextSize = 11,
		Font = Theme.Font,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = 8,
	}, row)
	Util.corner(box, 6)
	Util.stroke(box, Theme.Line, 1, 0.9)
	Util.padding(box, 8, 0)

	local default = opts.Default
	if default == nil then
		default = numeric and 0 or ""
	end
	local value = default
	local flag = opts.Flag
	local el = {
		Kind = "Textbox",
		Frame = row,
		Flag = flag,
		Value = value,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
	self:_addWidget(el)

	local updating = true
	box.Text = tostring(value)
	updating = false

	local function coerce(text)
		if numeric then
			local cleaned = string.gsub(tostring(text), "[^%d%.%-]", "")
			local number = tonumber(cleaned)
			if number == nil then
				number = 0
			end
			if opts.Min then
				number = math.max(number, opts.Min)
			end
			if opts.Max then
				number = math.min(number, opts.Max)
			end
			return number
		end
		return tostring(text)
	end

	local function apply(newValue, silent)
		value = coerce(newValue)
		el.Value = value
		if flag then
			win.flags[flag] = value
		end
		if not silent then
			if box.Text ~= tostring(value) then
				updating = true
				box.Text = tostring(value)
				updating = false
			end
			if type(opts.Changed) == "function" then
				local ok, err = pcall(opts.Changed, value)
				if not ok then
					warnErr("Textbox " .. tostring(opts.Name), err)
				end
			end
		end
	end

	el.Set = Util.setter(el, function(newValue, silent)
		apply(newValue, silent)
	end)
	el.Get = function()
		return value
	end

	box:GetPropertyChangedSignal("Text"):Connect(function()
		if updating or win._dead then
			return
		end
		local nextValue = numeric and (tonumber(string.gsub(box.Text, "[^%d%.%-]", "")) or 0) or box.Text
		if numeric then
			if opts.Min then
				nextValue = math.max(nextValue, opts.Min)
			end
			if opts.Max then
				nextValue = math.min(nextValue, opts.Max)
			end
		end
		value = nextValue
		el.Value = value
		if flag then
			win.flags[flag] = value
		end
		if type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, value)
			if not ok then
				warnErr("Textbox " .. tostring(opts.Name), err)
			end
		end
	end)

	box.FocusLost:Connect(function()
		if win._dead then
			return
		end
		apply(box.Text, true)
		updating = true
		box.Text = tostring(value)
		updating = false
	end)

	return el
end
-- ==========================================================================
-- Popup panels (dropdown and colour picker share the outside click logic)
-- ==========================================================================

function Window:_closePopup()
	local closer = self._popupClose
	self._popupClose = nil
	if closer then
		pcall(closer)
	end
	self:_clearPopupConn()
end

function Window:_anchorPopup(panel, anchor, width, height)
	local ax, ay, aw, ah = 0, 0, 0, 0
	pcall(function()
		local pos = anchor.AbsolutePosition
		local size = anchor.AbsoluteSize
		ax, ay, aw, ah = pos.X, pos.Y, size.X, size.Y
	end)
	local wx, wy = 0, 0
	pcall(function()
		wx = self.win.AbsolutePosition.X
		wy = self.win.AbsolutePosition.Y
	end)
	local scale = self._scale or 1
	local x = (ax - wx) / scale + aw - width
	local y = (ay - wy) / scale + ah + 6
	x = Util.clamp(x, 8, self._dw - width - 8)
	if y + height > self._dh - 8 then
		y = (ay - wy) / scale - height - 6
	end
	y = Util.clamp(y, Metrics.HEADER + 4, self._dh - height - 8)
	panel.Position = UDim2.fromOffset(x, y)
end

function Window:_openPopup(panel, anchor, width, height, closeFn)
	self:_closePopup()
	self._popupClose = closeFn
	panel.Visible = true
	panel.ZIndex = 45
	self:_anchorPopup(panel, anchor, width, height)

	local conn
	local function outside(input)
		if self._dead then
			if conn then
				conn:Disconnect()
			end
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape then
			if conn then
				conn:Disconnect()
			end
			self:_closePopup()
			return
		end
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
			return
		end
		local px, py, pw, ph = 0, 0, 0, 0
		pcall(function()
			local pos = panel.AbsolutePosition
			local size = panel.AbsoluteSize
			px, py, pw, ph = pos.X, pos.Y, size.X, size.Y
		end)
		local x = input.Position and input.Position.X or 0
		local y = input.Position and input.Position.Y or 0
		local hit = pw > 0 and ph > 0 and x >= px and x <= px + pw and y >= py and y <= py + ph
		local axp, ayp, awp, ahp = 0, 0, 0, 0
		pcall(function()
			local pos = anchor.AbsolutePosition
			local size = anchor.AbsoluteSize
			axp, ayp, awp, ahp = pos.X, pos.Y, size.X, size.Y
		end)
		local onAnchor = x >= axp and x <= axp + awp and y >= ayp and y <= ayp + ahp
		if not hit and not onAnchor then
			if conn then
				conn:Disconnect()
			end
			self:_closePopup()
		end
	end
	conn = UIS.InputBegan:Connect(outside)
	self._popupConn = conn
end

function Window:_clearPopupConn()
	if self._popupConn then
		pcall(function()
			self._popupConn:Disconnect()
		end)
		self._popupConn = nil
	end
end

-- ==========================================================================
-- Dropdown
-- ==========================================================================

function Card:Dropdown(opts)
	opts = opts or {}
	local win = self._win
	local values = {}
	for index, value in ipairs(opts.Values or {}) do
		values[index] = tostring(value)
	end
	local multi = opts.Multi == true
	local row = self:_row(Metrics.ROW)
	self:_rowLabel(row, opts, opts.Desc and 5 or 0, Theme.Text, 12, false)
	self:_rowDesc(row, opts, 23)

	local button = Util.new("TextButton", {
		Name = "DropdownButton",
		BackgroundColor3 = Theme.Sunken,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(132, 26),
		Text = "Select",
		TextColor3 = Theme.Text,
		TextSize = 10,
		Font = Theme.FontMed,
		TextTruncate = Enum.TextTruncate.AtEnd,
		AutoButtonColor = false,
		ZIndex = 8,
	}, row)
	Util.corner(button, 6)
	Util.stroke(button, Theme.Line, 1, 0.9)
	Icons.draw(button, "chevron", 10, Theme.Muted).Position = UDim2.new(1, -18, 0.5, -5)
	button.TextXAlignment = Enum.TextXAlignment.Left
	Util.padding(button, 8, 0)

	local value
	if multi then
		value = {}
		if type(opts.Default) == "table" then
			for _, entry in ipairs(opts.Default) do
				table.insert(value, tostring(entry))
			end
		elseif opts.Default ~= nil then
			table.insert(value, tostring(opts.Default))
		end
	else
		value = opts.Default ~= nil and tostring(opts.Default) or nil
	end

	local flag = opts.Flag
	local el = {
		Kind = "Dropdown",
		Frame = row,
		Flag = flag,
		Value = value,
		Multi = multi,
		Values = values,
		Searchable = #values > 12,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
	self:_addWidget(el)

	local function hasValue(candidate)
		if multi then
			for _, entry in ipairs(value) do
				if entry == candidate then
					return true
				end
			end
			return false
		end
		return value == candidate
	end

	local function display()
		local text = "Select"
		if multi then
			if #value == 0 then
				text = "None"
			elseif #value == 1 then
				text = value[1]
			else
				text = tostring(#value) .. " selected"
			end
		elseif value then
			text = tostring(value)
		end
		button.Text = text
		button.TextColor3 = (value == nil or (multi and #value == 0)) and Theme.Muted or Theme.Text
	end

	local panel = Util.new("Frame", {
		Name = "DropdownPanel",
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(176, 160),
		Visible = false,
		ZIndex = 45,
	}, win.win)
	Util.corner(panel, 8)
	Util.stroke(panel, Theme.Line, 1, 0.85)

	local hasSearch = #values > 12
	local listY = 6
	local searchBox = nil
	if hasSearch then
		searchBox = Util.new("TextBox", {
			Name = "DropdownSearch",
			BackgroundColor3 = Theme.Sunken,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(6, 6),
			Size = UDim2.new(1, -12, 0, 26),
			Text = "",
			PlaceholderText = "Search...",
			PlaceholderColor3 = Theme.Muted,
			TextColor3 = Theme.Text,
			TextSize = 10,
			Font = Theme.Font,
			TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false,
			ZIndex = 46,
		}, panel)
		Util.corner(searchBox, 5)
		Util.padding(searchBox, 8, 0)
		listY = 38
	end

	local listHeight = math.min(#values, 6) * 26 + 8
	local list = Util.new("ScrollingFrame", {
		Name = "DropdownList",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(4, listY),
		Size = UDim2.new(1, -8, 1, -listY - 6),
		CanvasSize = UDim2.fromOffset(0, #values * 26 + 4),
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Sub,
		ScrollBarImageTransparency = 0.6,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 46,
	}, panel)
	panel.Size = UDim2.fromOffset(176, listY + listHeight)

	local rows = {}

	local function paintRows()
		for index, entry in ipairs(rows) do
			local selected = hasValue(entry.value)
			entry.frame.BackgroundColor3 = selected and Theme.Accent or Theme.Panel
			entry.frame.BackgroundTransparency = selected and 0.75 or 1
			entry.label.TextColor3 = selected and Theme.Text or Theme.Sub
			if entry.check then
				entry.check.Visible = selected
			end
		end
	end

	local function onPick(option)
		if multi then
			local found = nil
			for index, entry in ipairs(value) do
				if entry == option then
					found = index
					break
				end
			end
			if found then
				table.remove(value, found)
			else
				table.insert(value, option)
			end
			el.Value = value
			if flag then
				win.flags[flag] = value
			end
			display()
			paintRows()
			if type(opts.Changed) == "function" then
				local ok, err = pcall(opts.Changed, value)
				if not ok then
					warnErr("Dropdown " .. tostring(opts.Name), err)
				end
			end
		else
			value = option
			el.Value = value
			if flag then
				win.flags[flag] = value
			end
			display()
			paintRows()
			win:_closePopup()
			if type(opts.Changed) == "function" then
				local ok, err = pcall(opts.Changed, value)
				if not ok then
					warnErr("Dropdown " .. tostring(opts.Name), err)
				end
			end
		end
	end

	for index, option in ipairs(values) do
		local optionRow = Util.new("TextButton", {
			Name = "Option_" .. option,
			BackgroundColor3 = Theme.Panel,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(4, 4 + (index - 1) * 26),
			Size = UDim2.new(1, -8, 0, 24),
			Text = "",
			AutoButtonColor = false,
			ZIndex = 47,
		}, list)
		Util.corner(optionRow, 5)
		local label = Util.titleLabel(optionRow, {
			Name = "OptionText",
			Text = option,
			TextSize = 10,
			TextColor3 = Theme.Sub,
			Position = UDim2.fromOffset(8, 0),
			Size = UDim2.new(1, -30, 1, 0),
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 48,
		})
		local check = Icons.draw(optionRow, "check", 12, Theme.White)
		check.Position = UDim2.new(1, -20, 0.5, -6)
		check.Visible = false
		optionRow.MouseEnter:Connect(function()
			if win._dead then
				return
			end
			Util.tween(optionRow, { BackgroundTransparency = 0.9 }, 0.1)
		end)
		optionRow.MouseLeave:Connect(function()
			if win._dead then
				return
			end
			Util.tween(optionRow, { BackgroundTransparency = hasValue(option) and 0.75 or 1 }, 0.1)
		end)
		optionRow.MouseButton1Click:Connect(function()
			if win._dead then
				return
			end
			onPick(option)
		end)
		table.insert(rows, { frame = optionRow, label = label, check = check, value = option })
	end

	if searchBox then
		searchBox:GetPropertyChangedSignal("Text"):Connect(function()
			if win._dead then
				return
			end
			local query = string.lower(tostring(searchBox.Text or ""))
			local y = 4
			for _, entry in ipairs(rows) do
				local match = query == "" or string.find(string.lower(entry.value), query, 1, true) ~= nil
				entry.frame.Visible = match
				if match then
					entry.frame.Position = UDim2.fromOffset(4, y)
					y = y + 26
				end
			end
			list.CanvasSize = UDim2.fromOffset(0, y + 4)
		end)
	end

	local function close()
		panel.Visible = false
		win:_clearPopupConn()
		win._popupClose = nil
	end

	button.MouseButton1Click:Connect(function()
		if win._dead then
			return
		end
		if panel.Visible then
			win:_closePopup()
			return
		end
		paintRows()
		win:_openPopup(panel, button, 176, panel.Size.Y.Offset, close)
		if searchBox then
			searchBox.Text = ""
			pcall(function()
				searchBox:CaptureFocus()
			end)
		end
	end)

	el.Set = Util.setter(el, function(newValue, silent)
		if multi then
			value = {}
			if type(newValue) == "table" then
				for _, entry in ipairs(newValue) do
					table.insert(value, tostring(entry))
				end
			elseif newValue ~= nil then
				table.insert(value, tostring(newValue))
			end
			el.Value = value
			if flag then
				win.flags[flag] = value
			end
		else
			value = newValue ~= nil and tostring(newValue) or nil
			el.Value = value
			if flag then
				win.flags[flag] = value
			end
		end
		display()
		paintRows()
		if not silent and type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, value)
			if not ok then
				warnErr("Dropdown " .. tostring(opts.Name), err)
			end
		end
	end)

	el.Get = function()
		if multi then
			local copy = {}
			for _, entry in ipairs(value) do
				table.insert(copy, entry)
			end
			return copy
		end
		return value
	end

	el.Open = function(state)
		if state == false then
			win:_closePopup()
		else
			paintRows()
			win:_openPopup(panel, button, 176, panel.Size.Y.Offset, close)
		end
	end

	el._panel = panel
	display()
	paintRows()
	return el
end

-- ==========================================================================
-- Colour picker
-- ==========================================================================

function Card:ColorPicker(opts)
	opts = opts or {}
	local win = self._win
	local row = self:_row(Metrics.ROW)
	self:_rowLabel(row, opts, opts.Desc and 5 or 0, Theme.Text, 12, false)
	self:_rowDesc(row, opts, 23)

	local color = opts.Default or Theme.Accent
	local flag = opts.Flag
	local hex = Util.hex(color)
	local el = {
		Kind = "ColorPicker",
		Frame = row,
		Flag = flag,
		Value = color,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
	self:_addWidget(el)

	local hexLabel = Util.titleLabel(row, {
		Name = "Hex",
		Text = hex,
		TextSize = 9,
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -34, 0.5, 0),
		Size = UDim2.fromOffset(58, 14),
		ZIndex = 8,
	})
	local swatch = Util.new("TextButton", {
		Name = "Swatch",
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(26, 22),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 8,
	}, row)
	Util.corner(swatch, 5)
	Util.stroke(swatch, Theme.White, 1, 0.8)

	local panel = Util.new("Frame", {
		Name = "ColorPanel",
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(184, 190),
		Visible = false,
		ZIndex = 45,
	}, win.win)
	Util.corner(panel, 8)
	Util.stroke(panel, Theme.Line, 1, 0.85)

	local sv = Util.new("Frame", {
		Name = "SaturationValue",
		BackgroundColor3 = Util.hsv(0, 1, 1),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.fromOffset(168, 118),
		ClipsDescendants = true,
		ZIndex = 46,
	}, panel)
	Util.corner(sv, 5)

	local whiteOverlay = Util.new("Frame", {
		Name = "White",
		BackgroundColor3 = Theme.White,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 47,
	}, sv)
	local okWhite = pcall(function()
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(Theme.White, Theme.White)
		gradient.Transparency = NumberSequence.new(0, 1)
		gradient.Parent = whiteOverlay
	end)
	if not okWhite then
		whiteOverlay.BackgroundTransparency = 0.5
	end

	local blackOverlay = Util.new("Frame", {
		Name = "Black",
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 48,
	}, sv)
	local okBlack = pcall(function()
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(Color3.fromRGB(0, 0, 0), Color3.fromRGB(0, 0, 0))
		gradient.Transparency = NumberSequence.new(1, 0)
		gradient.Rotation = 90
		gradient.Parent = blackOverlay
	end)
	if not okBlack then
		blackOverlay.BackgroundTransparency = 0.5
	end

	local svCursor = Util.new("Frame", {
		Name = "Cursor",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(10, 10),
		Position = UDim2.fromScale(1, 0),
		ZIndex = 49,
	}, sv)
	Util.corner(svCursor, 5)
	Util.stroke(svCursor, Theme.White, 2, 0)

	local hueBar = Util.new("Frame", {
		Name = "Hue",
		BackgroundColor3 = Util.hsv(0, 1, 1),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(8, 134),
		Size = UDim2.fromOffset(168, 14),
		ClipsDescendants = true,
		ZIndex = 46,
	}, panel)
	Util.corner(hueBar, 4)
	pcall(function()
		local gradient = Instance.new("UIGradient")
		local stops = {}
		for step = 0, 6 do
			table.insert(stops, ColorSequenceKeypoint.new(step / 6, Util.hsv(step / 6, 1, 1)))
		end
		gradient.Color = ColorSequence.new(stops)
		gradient.Parent = hueBar
	end)
	local hueCursor = Util.new("Frame", {
		Name = "HueCursor",
		BackgroundColor3 = Theme.White,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(4, 18),
		ZIndex = 48,
	}, hueBar)
	Util.corner(hueCursor, 2)

	local readout = Util.titleLabel(panel, {
		Name = "Readout",
		Text = hex,
		TextSize = 10,
		TextColor3 = Theme.Sub,
		Position = UDim2.fromOffset(8, 158),
		Size = UDim2.fromOffset(100, 16),
		ZIndex = 47,
	})
	local done = Util.new("TextButton", {
		Name = "Done",
		BackgroundColor3 = Theme.Raised,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 156),
		Size = UDim2.fromOffset(52, 20),
		Text = "Done",
		TextColor3 = Theme.Sub,
		TextSize = 10,
		Font = Theme.FontMed,
		AutoButtonColor = false,
		ZIndex = 47,
	}, panel)
	Util.corner(done, 5)

	local hue, sat, val = Util.toHSV(color)

	local function paint(animate)
		local pure = Util.hsv(hue, 1, 1)
		sv.BackgroundColor3 = pure
		hueBar.BackgroundColor3 = pure
		local hexNow = Util.hex(color)
		hexLabel.Text = hexNow
		readout.Text = hexNow
		swatch.BackgroundColor3 = color
		svCursor.Position = UDim2.fromScale(sat, 1 - val)
		pcall(function()
			hueCursor.Position = UDim2.fromScale(hue, 0.5)
		end)
		if animate then
			Util.tween(swatch, { BackgroundColor3 = color }, 0.1)
		end
	end

	local function commit(silent)
		el.Value = color
		if flag then
			win.flags[flag] = color
		end
		paint(true)
		if not silent and type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, color)
			if not ok then
				warnErr("ColorPicker " .. tostring(opts.Name), err)
			end
		end
	end

	local function fromHSV()
		color = Util.hsv(hue, sat, val)
	end

	local svDragging = false
	local hueDragging = false

	local function pointOn(frame, input)
		local x, y, w, h = 0, 0, 0, 0
		pcall(function()
			x = frame.AbsolutePosition.X
			y = frame.AbsolutePosition.Y
			w = frame.AbsoluteSize.X
			h = frame.AbsoluteSize.Y
		end)
		if w <= 0 or h <= 0 then
			return nil
		end
		return Util.clamp((input.Position.X - x) / w, 0, 1), Util.clamp((input.Position.Y - y) / h, 0, 1)
	end

	sv.InputBegan:Connect(function(input)
		if win._dead then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			svDragging = true
			local sx, sy = pointOn(sv, input)
			if sx then
				sat, val = sx, 1 - sy
				fromHSV()
				commit(false)
			end
		end
	end)
	hueBar.InputBegan:Connect(function(input)
		if win._dead then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			hueDragging = true
			local sx = pointOn(hueBar, input)
			if sx then
				hue = sx
				fromHSV()
				commit(false)
			end
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if win._dead then
			return
		end
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseMovement and kind ~= Enum.UserInputType.Touch then
			return
		end
		if svDragging then
			local sx, sy = pointOn(sv, input)
			if sx then
				sat, val = sx, 1 - sy
				fromHSV()
				commit(false)
			end
		elseif hueDragging then
			local sx = pointOn(hueBar, input)
			if sx then
				hue = sx
				fromHSV()
				commit(false)
			end
		end
	end)
	UIS.InputEnded:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			svDragging = false
			hueDragging = false
		end
	end)

	local function close()
		panel.Visible = false
		win:_clearPopupConn()
		win._popupClose = nil
	end

	swatch.MouseButton1Click:Connect(function()
		if win._dead then
			return
		end
		if panel.Visible then
			win:_closePopup()
			return
		end
		paint(false)
		win:_openPopup(panel, swatch, 184, 190, close)
	end)
	done.MouseButton1Click:Connect(function()
		if not win._dead then
			win:_closePopup()
		end
	end)

	el.Set = Util.setter(el, function(newColor, silent)
		if typeof(newColor) == "Color3" then
			color = newColor
		end
		hue, sat, val = Util.toHSV(color)
		paint(false)
		el.Value = color
		if flag then
			win.flags[flag] = color
		end
		if not silent and type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, color)
			if not ok then
				warnErr("ColorPicker " .. tostring(opts.Name), err)
			end
		end
	end)
	el.Get = function()
		return color
	end
	el._panel = panel

	paint(false)
	return el
end
-- ==========================================================================
-- Categories
-- ==========================================================================

local Category = {}
Category.__index = Category

function Window:GetCategory(name)
	if name == nil then
		return nil
	end
	local direct = self._categoryByName[tostring(name)]
	if direct then
		return direct
	end
	local lower = string.lower(tostring(name))
	for _, cat in ipairs(self._categories) do
		if string.lower(cat.Name) == lower then
			return cat
		end
	end
	return nil
end

function Window:_createCategory(name, icon)
	name = tostring(name or "Category")
	local cat = setmetatable({}, Category)
	cat._win = self
	cat.Name = name
	cat.Icon = icon or "settings"

	cat._cards = {}
	cat._page = Util.new("Frame", {
		Name = "Page_" .. name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		Visible = false,
		ZIndex = 5,
	}, self.content)
	if self._auto then
		-- The page is not in the tree in auto mode. It stays as an empty
		-- holder so the manual path and the API keep working.
		pcall(function()
			cat._page.Parent = self._holder
		end)
	end

	local button = Util.new("TextButton", {
		Name = "Category_" .. name,
		BackgroundColor3 = Theme.Accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.fromOffset(Metrics.SIDEBAR - 20, 28),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 8,
	}, self.categoryList)
	Util.corner(button, 7)
	cat._button = button

	cat._bar = Util.new("Frame", {
		Name = "ActiveBar",
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 6),
		Size = UDim2.fromOffset(3, 16),
		Visible = false,
		ZIndex = 9,
	}, button)
	Util.corner(cat._bar, 2)

	local iconHolder = Icons.draw(button, cat.Icon, 15, Theme.Sub)
	iconHolder.Position = UDim2.fromOffset(11, 6)
	cat._icon = iconHolder
	cat._label = Util.titleLabel(button, {
		Name = "CategoryName",
		Text = name,
		Font = Theme.FontMed,
		TextSize = 11,
		TextColor3 = Theme.Sub,
		Position = UDim2.fromOffset(34, 0),
		Size = UDim2.new(1, -38, 1, 0),
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 9,
	})

	local chip = Util.new("TextButton", {
		Name = "Chip_" .. name,
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(96, 44),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 9,
	}, self.chipList)
	Util.corner(chip, 8)
	cat._chip = chip
	cat._chipIcon = Icons.draw(chip, cat.Icon, 13, Theme.Sub)
	cat._chipIcon.Position = UDim2.fromOffset(10, 15)
	cat._chipLabel = Util.titleLabel(chip, {
		Name = "ChipName",
		Text = name,
		Font = Theme.FontMed,
		TextSize = 11,
		TextColor3 = Theme.Sub,
		Position = UDim2.fromOffset(30, 0),
		Size = UDim2.new(1, -34, 1, 0),
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 10,
	})
	cat._chipWidth = 30 + Util.measure(name, 11) + 16

	local function choose()
		if not self._dead then
			self:_selectCategory(cat.Name)
		end
	end
	button.MouseButton1Click:Connect(choose)
	chip.MouseButton1Click:Connect(choose)

	button.MouseEnter:Connect(function()
		if self._dead or self._active == cat then
			return
		end
		Util.tween(button, { BackgroundTransparency = 0.9 }, 0.12)
	end)
	button.MouseLeave:Connect(function()
		if self._dead or self._active == cat then
			return
		end
		Util.tween(button, { BackgroundTransparency = 1 }, 0.12)
	end)

	table.insert(self._categories, cat)
	self._categoryByName[name] = cat
	if string.lower(name) == "settings" then
		self:_buildSizeCard(cat)
	end
	self:_layoutSidebar()
	self:_layoutChips()
	return cat
end

function Window:CreateCategory(name, icon)
	return self:_createCategory(name, icon)
end

function Window:_createDefaultCategories()
	local defaults = {
		{ "Combat", "sword" },
		{ "Rage", "flame" },
		{ "Farm", "sprout" },
		{ "Movement", "run" },
		{ "Visuals", "eye" },
		{ "Teleport", "bolt" },
		{ "Player", "user" },
		{ "Utility", "sliders" },
		{ "Settings", "gear" },
	}
	for _, entry in ipairs(defaults) do
		self:_createCategory(entry[1], entry[2])
	end
end

function Window:_refreshSidebar()
	for _, cat in ipairs(self._categories) do
		local active = cat == self._active
		if cat._button then
			cat._button.BackgroundTransparency = active and 0.82 or 1
			cat._bar.Visible = active
			cat._label.TextColor3 = active and Theme.Text or Theme.Sub
			Icons.paint(cat._icon, active and Theme.White or Theme.Sub)
		end
		if cat._chip then
			cat._chip.BackgroundColor3 = active and Theme.Accent or Theme.Raised
			cat._chip.BackgroundTransparency = active and 0 or 0.4
			cat._chipLabel.TextColor3 = active and Theme.White or Theme.Sub
			Icons.paint(cat._chipIcon, active and Theme.White or Theme.Sub)
		end
	end
end

function Window:_selectCategory(name, silent)
	local cat = self:GetCategory(name)
	if not cat or self._dead then
		return
	end
	self._active = cat
	if self._search ~= "" then
		self._search = ""
		if self.searchInput then
			self.searchInput.Text = ""
		end
	end
	for _, item in ipairs(self._categories) do
		item._page.Visible = (item == cat)
	end
	self.searchPage.Visible = false
	self:_refreshSidebar()
	self:_stackActivePage()
	if self._auto then
		pcall(function()
			self.content.CanvasPosition = Vector2.new(0, 0)
		end)
	end
	self:_scrollToTop()
end

function Category:CreateCard(opts)
	local card = Card.new(self, opts)
	self._win:_stackActivePage()
	return card
end

function Category:Feature(opts)
	if not self._featureCard then
		self._featureCard = Card.new(self, { Title = "" })
	end
	local el = self._featureCard:FeatureRow(opts)
	self._win:_stackActivePage()
	return el
end

function Category:GetName()
	return self.Name
end

function Category:Select()
	self._win:_selectCategory(self.Name)
end

-- ==========================================================================
-- Search across categories
-- ==========================================================================

function Window:_clearSearchEntries()
	for _, entry in ipairs(self._searchEntries) do
		if entry.frame and entry.frame.Parent then
			pcall(function()
				entry.frame:Destroy()
			end)
		end
	end
	self._searchEntries = {}
end

function Window:_stackSearch()
	if not self.searchPage then
		return 0
	end
	local y = Metrics.PAD
	for _, entry in ipairs(self._searchEntries) do
		entry.frame.Position = UDim2.fromOffset(Metrics.PAD, y)
		if entry.card then
			entry.frame.Size = UDim2.new(1, -Metrics.PAD * 2, 0, entry.h)
		else
			entry.frame.Size = UDim2.new(1, -Metrics.PAD * 2, 0, entry.h)
		end
		y = y + entry.h + (entry.card and Metrics.CARD_GAP or 6)
	end
	self.searchPage.Size = UDim2.new(1, 0, 0, y)
	self.content.CanvasSize = UDim2.fromOffset(0, math.max(y, 1))
	return y
end

function Window:_applySearch()
	if self._dead then
		return
	end
	local query = string.lower(string.gsub(tostring(self._search or ""), "^%s*(.-)%s*$", "%1"))
	if query == "" then
		self:_clearSearchEntries()
		self.searchPage.Visible = false
		for _, cat in ipairs(self._categories) do
			for _, card in ipairs(cat._cards) do
				if card.Frame.Parent ~= cat._page then
					card.Frame.Parent = cat._page
				end
			end
			cat._page.Visible = (cat == self._active)
		end
		self:_refreshSidebar()
		self:_stackActivePage()
		self:_scrollToTop()
		return
	end

	for _, cat in ipairs(self._categories) do
		cat._page.Visible = false
		for _, card in ipairs(cat._cards) do
			if card.Frame.Parent ~= cat._page then
				card.Frame.Parent = cat._page
			end
		end
	end
	self.searchPage.Visible = true
	self:_clearSearchEntries()

	local matches = 0
	for _, cat in ipairs(self._categories) do
		local found = {}
		local categoryMatch = string.find(string.lower(cat.Name), query, 1, true) ~= nil
		for _, card in ipairs(cat._cards) do
			if categoryMatch or card:_matches(query) then
				table.insert(found, card)
			end
		end
		if #found > 0 then
			local heading = Util.titleLabel(self.searchPage, {
				Name = "SearchHeading_" .. cat.Name,
				Text = string.upper(cat.Name),
				Font = Theme.FontBold,
				TextSize = 10,
				TextColor3 = Theme.Accent,
				Position = UDim2.fromOffset(Metrics.PAD, 0),
				Size = UDim2.new(1, -Metrics.PAD * 2, 0, 16),
				ZIndex = 6,
			})
			table.insert(self._searchEntries, { frame = heading, h = 16, card = false })
			for _, card in ipairs(found) do
				card.Frame.Parent = self.searchPage
				table.insert(self._searchEntries, { frame = card.Frame, h = card._h, card = true })
				matches = matches + 1
			end
		end
	end

	if matches == 0 then
		local empty = Util.titleLabel(self.searchPage, {
			Name = "NoResults",
			Text = "No features match \"" .. tostring(self._search) .. "\"",
			TextSize = 11,
			TextColor3 = Theme.Muted,
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(0, 20),
			Size = UDim2.new(1, 0, 0, 40),
			ZIndex = 6,
		})
		table.insert(self._searchEntries, { frame = empty, h = 40, card = false })
	end
	self:_stackSearch()
	self:_scrollToTop()
end

-- ==========================================================================
-- Config values and the Config API
-- ==========================================================================

local function typeName(value)
	if typeof then
		local ok, name = pcall(typeof, value)
		if ok then
			return name
		end
	end
	return type(value)
end

local function encodeValue(value)
	if value == nil then
		return { __type = "None" }
	end
	local kind = typeName(value)
	if kind == "Color3" then
		return {
			__type = "Color3",
			r = Util.round(value.R * 255),
			g = Util.round(value.G * 255),
			b = Util.round(value.B * 255),
		}
	end
	if kind == "EnumItem" then
		local text = tostring(value)
		local enumName = string.match(text, "Enum%.([%w_]+)%.")
		if not enumName and value.EnumType then
			enumName = string.match(tostring(value.EnumType), "Enum%.([%w_]+)")
		end
		return { __type = "Enum", enum = enumName, name = value.Name }
	end
	if kind == "table" then
		local list = {}
		for _, item in ipairs(value) do
			table.insert(list, encodeValue(item))
		end
		return { __type = "Array", value = list }
	end
	if kind == "boolean" or kind == "number" or kind == "string" then
		return value
	end
	return { __type = "None" }
end

local function decodeValue(value)
	if type(value) ~= "table" then
		return value
	end
	local kind = value.__type
	if kind == "None" then
		return nil
	elseif kind == "Color3" then
		return Color3.fromRGB(tonumber(value.r) or 0, tonumber(value.g) or 0, tonumber(value.b) or 0)
	elseif kind == "Enum" then
		if not value.enum or not value.name then
			return nil
		end
		local ok, item = pcall(function()
			return Enum[value.enum][value.name]
		end)
		if ok then
			return item
		end
		return nil
	elseif kind == "Array" then
		local list = {}
		for _, item in ipairs(value.value or {}) do
			table.insert(list, decodeValue(item))
		end
		return list
	end
	return value
end

local Config = {}
Config.__index = Config

function Config.new(win)
	return setmetatable({ _win = win }, Config)
end

function Config:Save()
	local data = {
		__type = "FIASConfig",
		Version = 1,
		Flags = {},
		Window = {
			x = self._win._ox,
			y = self._win._oy,
			w = self._win._dw,
			h = self._win._dh,
			phone = self._win._phone == true,
		},
	}
	for flag, value in pairs(self._win.flags) do
		data.Flags[flag] = encodeValue(value)
	end
	self._win._lastConfig = data
	return data
end

function Config:Load(cfg)
	if type(cfg) == "string" then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(cfg)
		end)
		if ok and type(decoded) == "table" then
			cfg = decoded
		end
	end
	if type(cfg) ~= "table" then
		return 0
	end
	local flags = cfg.Flags or cfg.flags or cfg
	local applied = 0
	for flag, raw in pairs(flags) do
		if flag ~= "__type" and flag ~= "Version" and flag ~= "Window" and flag ~= "Flags" then
			local el = self._win._flagMap and self._win._flagMap[flag]
			if el and el.Set then
				el.Set(decodeValue(raw), false)
				applied = applied + 1
			end
		end
	end
	local window = cfg.Window or cfg.window
	if type(window) == "table" then
		if tonumber(window.x) then
			self._win._ox = tonumber(window.x)
		end
		if tonumber(window.y) then
			self._win._oy = tonumber(window.y)
		end
		if tonumber(window.w) then
			self._win._dw = tonumber(window.w)
		end
		if tonumber(window.h) then
			self._win._dh = tonumber(window.h)
		end
		self._win:_applyLayout()
	end
	return applied
end

function Config:Restore()
	local count = 0
	for _, el in ipairs(self._win._widgets) do
		if el._hasDefault and el.Set then
			el.Set(Util.copy(el._default), false)
			count = count + 1
		end
	end
	return count
end

function Config:Print()
	local data = self:Save()
	local ok, text = pcall(function()
		return HttpService:JSONEncode(data)
	end)
	if not ok or type(text) ~= "string" then
		text = "{}"
	end
	local copied = false
	if setclipboard then
		copied = pcall(setclipboard, text)
	end
	print("[FightSchoolUI] Config for " .. tostring(self._win.Title) .. (copied and " (copied to the clipboard)" or "") .. ":")
	print(text)
	if self._win.Notify then
		self._win:Notify({ Title = "Config", Content = copied and "Copied to the clipboard." or "Printed to the console.", Type = "success" })
	end
	return data
end

function Window:SaveConfig()
	return self.Config:Save()
end

function Window:LoadConfig(cfg)
	return self.Config:Load(cfg)
end

function Window:RestoreDefaults()
	return self.Config:Restore()
end

function Window:PrintConfig()
	return self.Config:Print()
end

function Window:GetFlag(flag)
	return self.flags[flag]
end

function Window:SetFlag(flag, value)
	local el = self._flagMap and self._flagMap[flag]
	if el and el.Set then
		el.Set(value, false)
	else
		self.flags[flag] = value
	end
end

function Window:GetKeybinds()
	local list = {}
	for _, entry in ipairs(self._keybinds or {}) do
		table.insert(list, entry)
	end
	return list
end

-- ==========================================================================
-- Layout memory
-- ==========================================================================

function Window:_splitLayoutPath()
	return tostring(self._configFolder) .. "/layout.json"
end

function Window:_saveLayout()
	local data = {
		x = self._ox,
		y = self._oy,
		w = self._dw,
		h = self._dh,
		phone = self._phone == true,
	}
	ENV.FightSchoolUILayout = data
	pcall(function()
		if makefolder and isfolder and not isfolder(tostring(self._configFolder)) then
			makefolder(tostring(self._configFolder))
		end
		if writefile then
			writefile(self:_splitLayoutPath(), HttpService:JSONEncode(data))
		end
	end)
end

function Window:_loadLayout()
	local data = rawget(ENV, "FightSchoolUILayout")
	if type(data) ~= "table" then
		local ok, decoded = pcall(function()
			if readfile and isfile and isfile(tostring(self._configFolder) .. "/layout.json") then
				return HttpService:JSONDecode(readfile(tostring(self._configFolder) .. "/layout.json"))
			end
			return nil
		end)
		if ok and type(decoded) == "table" then
			data = decoded
		end
	end
	if type(data) ~= "table" then
		return
	end
	local vp = Metrics.viewport()
	local phone = vp.X < 760
	if (data.phone == true) ~= phone then
		return
	end
	if tonumber(data.w) then
		self._dw = tonumber(data.w)
	end
	if tonumber(data.h) then
		self._dh = tonumber(data.h)
	end
	if tonumber(data.x) then
		self._ox = tonumber(data.x)
	end
	if tonumber(data.y) then
		self._oy = tonumber(data.y)
	end
	self._phone = phone
end

-- ==========================================================================
-- Live status, visibility and the hide key
-- ==========================================================================

function Window:_updateStatus()
	if self._dead then
		return
	end
	local ping = 0
	pcall(function()
		local stats = game:GetService("Stats")
		ping = stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	local players = 0
	pcall(function()
		players = #Players:GetPlayers()
	end)
	local fps = math.floor((self._fps or 60) + 0.5)
	if self.fpsLabel then
		self.fpsLabel.Text = "FPS " .. tostring(fps)
	end
	if self.pingLabel then
		self.pingLabel.Text = "Ping " .. tostring(math.floor(ping + 0.5))
	end
	if self.playersLabel then
		self.playersLabel.Text = "Players " .. tostring(players)
	end
end

function Window:_startLoops()
	self._fps = 60
	self._frameCount = 0
	local ok, conn = pcall(function()
		return RunService.Heartbeat:Connect(function()
			if not self._dead then
				self._frameCount = (self._frameCount or 0) + 1
			end
		end)
	end)
	if ok and conn then
		table.insert(self._conns, conn)
	end

	task.spawn(function()
		while not self._dead do
			if (self._frameCount or 0) > 0 then
				self._fps = self._frameCount
				self._frameCount = 0
			end
			self:_updateStatus()
			task.wait(1)
		end
	end)

	pcall(function()
		local camera = workspace.CurrentCamera
		if camera then
			table.insert(self._conns, camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				if not self._dead then
					self:_applyLayout()
				end
			end))
		end
	end)
	self:_updateStatus()
end

function Window:_bindGlobalKeys()
	local conn = UIS.InputBegan:Connect(function(input)
		if self._dead or self._confirm then
			return
		end
		local focused = false
		pcall(function()
			focused = UIS:GetFocusedTextBox() ~= nil
		end)
		if not focused and self._toggleKey and input.KeyCode == self._toggleKey then
			self:SetVisible(not self._visible)
			if self._visible then
				self:Log("Window shown")
			end
			return
		end
		if focused then
			return
		end
		if self._binding then
			return
		end
		for _, entry in ipairs(self._keybinds or {}) do
			local bound = entry.Get and entry.Get() or nil
			if bound ~= nil and (bound == input.KeyCode or bound == input.UserInputType) then
				if type(entry.OnPressed) == "function" then
					pcall(entry.OnPressed)
				end
			end
		end
	end)
	table.insert(self._conns, conn)
end

function Window:SetVisible(state)
	state = state ~= false
	if self._dead then
		return
	end
	self._visible = state
	if self.win then
		self.win.Visible = state
	end
	if self.shadow then
		if self._phone == nil then
			self._phone = Metrics.isPhone(Metrics.viewport())
		end
		self.shadow.Visible = state and not self._phone
	end
	if self.blur then
		pcall(function()
			self.blur.Enabled = state and self._blurEnabled ~= false
		end)
	end
	self:_syncRestoreVisibility()
	if not state then
		self:_closePopup()
	end
end

function Window:IsVisible()
	return self._visible == true
end

function Window:SetScale(multiplier)
	self._scaleMul = Util.clamp(tonumber(multiplier) or 1, 0.7, 1.5)
	self:_applyLayout()
	return self._scaleMul
end

function Window:GetScale()
	return self._scaleMul or 1
end

-- The UI Scale row: a 60% to 100% size control on top of the window scale.
function Window:SetSizeScale(value)
	value = Util.clamp(tonumber(value) or 1, Metrics.SIZE_MIN, Metrics.SIZE_MAX)
	self._sizeMul = value
	ENV.FIAS_UI_SCALE = value
	self._fitFactor = 1
	self._shiftX = 0
	self._shiftY = 0
	self:_refreshSizeRow()
	self:_applyLayout()
	return value
end

function Window:GetSizeScale()
	return self._sizeMul or 1
end

function Window:_refreshSizeRow()
	local row = self._sizeRow
	if not row or not row.readout then
		return
	end
	pcall(function()
		row.readout.Text = tostring(math.floor((self._sizeMul or 1) * 100 + 0.5)) .. "%"
	end)
end

function Window:_buildSizeCard(category)
	if self._sizeRow or not category then
		return
	end
	local card = category:CreateCard({ Title = "UI Scale", Desc = "Size of the hub on this screen. 60% to 100%." })
	local height = Metrics.BUTTON
	local row = card:_row(height)
	row.BackgroundColor3 = Theme.Raised
	row.BackgroundTransparency = 0.55
	Util.corner(row, 8)
	Util.titleLabel(row, {
		Name = "SizeName",
		Text = "UI Scale",
		Font = Theme.FontMed,
		TextSize = 11,
		TextColor3 = Theme.Text,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -140, 1, 0),
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 7,
	})
	local function stepButton(text, name, x)
		local button = Util.new("TextButton", {
			Name = name,
			BackgroundColor3 = Theme.Raised,
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, x, 0.5, 0),
			Size = UDim2.fromOffset(30, 28),
			Text = text,
			TextColor3 = Theme.Text,
			TextSize = 14,
			Font = Theme.FontBold,
			AutoButtonColor = false,
			ZIndex = 8,
		}, row)
		Util.corner(button, 6)
		return button
	end
	local plus = stepButton("+", "SizePlus", -10)
	local minus = stepButton("-", "SizeMinus", -80)
	local readout = Util.titleLabel(row, {
		Name = "SizeReadout",
		Text = "90%",
		Font = Theme.FontBold,
		TextSize = 11,
		TextColor3 = Theme.Sub,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -44, 0.5, 0),
		Size = UDim2.fromOffset(38, 16),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 8,
	})
	card:_addRow(row, height)
	minus.MouseButton1Click:Connect(function()
		if not self._dead then
			self:SetSizeScale((self._sizeMul or 1) - Metrics.SIZE_STEP)
		end
	end)
	plus.MouseButton1Click:Connect(function()
		if not self._dead then
			self:SetSizeScale((self._sizeMul or 1) + Metrics.SIZE_STEP)
		end
	end)
	self._sizeRow = { card = card, frame = row, minus = minus, plus = plus, readout = readout }
	self:_refreshSizeRow()
end

function Window:SetBlur(state)
	self._blurEnabled = state ~= false
	if self.blur then
		pcall(function()
			self.blur.Enabled = self._blurEnabled and self._visible ~= false
		end)
	end
	return self._blurEnabled
end

function Window:SetConsoleButton(state)
	if self.consoleButton then
		self.consoleButton.Visible = state ~= false
	end
end

function Window:CreateCard(categoryName, opts)
	local cat = self:GetCategory(categoryName)
	if not cat then
		cat = self:_createCategory(categoryName)
	end
	return cat:CreateCard(opts)
end

-- ==========================================================================
-- Overlap check
-- ==========================================================================

function Window:CheckOverlaps(vp)
	if self._auto then
		-- Roblox places the cards; there is nothing of ours to overlap.
		return {}
	end
	if vp == nil then
		vp = Metrics.viewport()
	elseif type(vp) == "table" and vp.X then
		vp = Vector2.new(vp.X, vp.Y or 0)
	end
	local geom = Metrics.geometry(self._dw, self._dh, vp)
	local mode = geom.mode
	local d = Metrics.dims(mode)
	local b = geom.blocks
	local rects = {}
	local overlaps = {}

	local function add(rect)
		table.insert(rects, rect)
		return rect
	end

	local blocks = { b.header }
	if b.sidebar then
		table.insert(blocks, b.sidebar)
	end
	if b.chips then
		table.insert(blocks, b.chips)
	end
	table.insert(blocks, b.content)
	table.insert(blocks, b.status)
	for _, block in ipairs(blocks) do
		add(block)
	end

	local function clash(a, c)
		local hit = Metrics.intersect(a, c)
		if hit then
			table.insert(overlaps, a.name .. " x " .. c.name)
		end
	end

	for i = 1, #blocks do
		for j = i + 1, #blocks do
			clash(blocks[i], blocks[j])
		end
	end

	-- Every block must sit inside the window.
	for _, block in ipairs(blocks) do
		if block.x < -0.5 or block.y < -0.5 or block.x + block.w > geom.dw + 0.5 or block.y + block.h > geom.dh + 0.5 then
			table.insert(overlaps, block.name .. " is outside the window")
		end
	end

	local activeCat = self._active
	if activeCat and activeCat._page then
		local cards = activeCat._cards or {}
		local cols, colW = 1, math.max(b.content.w - d.PAD * 2, 1)
		if mode == "landscape" then
			cols, colW = Metrics.columns(b.content.w, d.PAD, d.CARD_GAP, Metrics.LAND_CARD_COLS_AT)
		elseif mode ~= "desktop" then
			cols, colW = Metrics.columns(b.content.w, d.PAD, d.CARD_GAP)
		end
		local y = d.PAD
		local rowH = 0
		local cardRects = {}
		for i, card in ipairs(cards) do
			local col = 0
			if cols == 2 then
				col = (i - 1) % 2
			end
			local cardRect = add(Metrics.rect("Card[" .. tostring(card.Title) .. "]", b.content.x + d.PAD + col * (colW + d.CARD_GAP), b.content.y + y, colW, card._h))
			-- Cards scroll inside Content, so only the width and the start row
			-- must sit inside the content box. A card below the fold is clipped
			-- by the ScrollingFrame, not drawn over the status bar.
			if cardRect.x < b.content.x or cardRect.x + cardRect.w > b.content.x + b.content.w + 0.5 then
				table.insert(overlaps, cardRect.name .. " is outside Content width")
			end
			if cardRect.y < b.content.y + d.PAD then
				table.insert(overlaps, cardRect.name .. " starts above Content")
			end
			for _, other in ipairs(cardRects) do
				clash(other, cardRect)
			end
			table.insert(cardRects, cardRect)

			local rowPrevious = nil
			for _, row in ipairs(card._rows) do
				local rowY = cardRect.y + row.frame.Position.Y.Offset
				local rowRect = add(Metrics.rect("Row", cardRect.x + d.CARD_PAD, rowY, cardRect.w - d.CARD_PAD * 2, row.h))
				if rowRect.x < cardRect.x or rowRect.x + rowRect.w > cardRect.x + cardRect.w then
					table.insert(overlaps, "Row wider than " .. cardRect.name)
				end
				if rowY < cardRect.y or rowY + row.h > cardRect.y + cardRect.h then
					table.insert(overlaps, "Row taller than " .. cardRect.name)
				end
				if rowPrevious then
					clash(rowPrevious, rowRect)
				end
				rowPrevious = rowRect
			end
			if card._h > rowH then
				rowH = card._h
			end
			if cols == 1 or i % cols == 0 then
				y = y + rowH + d.CARD_GAP
				rowH = 0
			end
		end
	end

	local statusPrevious = nil
	for _, item in ipairs(self:_statusRectsFor(b.status.w, mode)) do
		local rect = add(Metrics.rect(item.name, b.status.x + item.x, b.status.y, item.w, b.status.h))
		if rect.x < b.status.x - 0.5 or rect.x + rect.w > b.status.x + b.status.w + 0.5 then
			table.insert(overlaps, item.name .. " is outside StatusBar")
		end
		if statusPrevious then
			clash(statusPrevious, rect)
		end
		statusPrevious = rect
	end

	print(string.format("[FightSchoolUI] Overlap %dx%d: %d overlaps, %d rects", Util.round(vp.X), Util.round(vp.Y), #overlaps, #rects))
	for _, message in ipairs(overlaps) do
		print("  ! " .. message)
	end
	self._lastCheck = overlaps
	return overlaps
end

function Window:CheckPhoneFit(vp)
	if type(vp) == "table" and vp.X then
		vp = Vector2.new(vp.X, vp.Y or 0)
	end
	if not vp then
		vp = Metrics.viewport()
	end
	local problems = {}
	local mode = Metrics.mode(vp)
	local previous = Metrics._vpOverride
	local previousFit = self._fitFactor
	self._fitFactor = 1
	Metrics._vpOverride = vp
	local ok, err = pcall(function()
		self:_applyLayout()
	end)
	if not ok then
		Metrics._vpOverride = previous
		table.insert(problems, "layout failed: " .. tostring(err))
		return problems
	end

	local d = Metrics.dims(mode)
	local scale = math.max(self._scale, 0.01)
	local winH = (self._minimized and d.HEADER or self._dh) * scale
	local winW = self._dw * scale
	local x0 = (vp.X - winW) / 2
	local y0 = (vp.Y - winH) / 2
	local margin = Metrics.PHONE_MARGIN
	if x0 < margin - 0.5 or y0 < margin - 0.5 or x0 + winW > vp.X - margin + 0.5 or y0 + winH > vp.Y - margin + 0.5 then
		table.insert(problems, string.format("window %.0fx%.0f at %.1f,%.1f does not fit %dx%d with %d px margin", winW, winH, x0, y0, vp.X, vp.Y, margin))
	end

	local b = self._geom.blocks
	local blocks = {}
	for _, block in ipairs({ b.header, b.chips, b.sidebar, b.content, b.status }) do
		if block then
			table.insert(blocks, block)
			if block.x < -0.5 or block.y < -0.5 or block.x + block.w > self._dw + 0.5 or block.y + block.h > self._dh + 0.5 then
				table.insert(problems, string.format("%s (%d,%d %dx%d) is outside the window", block.name, block.x, block.y, block.w, block.h))
			end
		end
	end
	for i = 1, #blocks do
		for j = i + 1, #blocks do
			local hit = Metrics.intersect(blocks[i], blocks[j])
			if hit then
				table.insert(problems, blocks[i].name .. " overlaps " .. blocks[j].name)
			end
		end
	end
	if b.header.y < d.TOP - 0.5 then
		table.insert(problems, "header is under the notch space")
	end
	if b.status.y + b.status.h > self._dh - d.BOTTOM + 0.5 then
		table.insert(problems, "status bar is under the home bar space")
	end
	if b.content.y + b.content.h > b.status.y + 0.5 then
		table.insert(problems, "content runs into the status bar")
	end
	if mode == "landscape" then
		-- The notch sits on a side edge. Keep it free inside the window, and
		-- make sure the sidebar holds all 9 categories without clipping.
		local side = self._geom.side or 0
		if side > 0 then
			if b.header.x < side - 0.5 or b.header.x + b.header.w > self._dw - side + 0.5 then
				table.insert(problems, "header does not keep the side safe inset")
			end
			if b.status.x < side - 0.5 or b.status.x + b.status.w > self._dw - side + 0.5 then
				table.insert(problems, "status bar does not keep the side safe inset")
			end
			if b.content.x < side - 0.5 or b.content.x + b.content.w > self._dw - side + 0.5 then
				table.insert(problems, "content does not keep the side safe inset")
			end
		end
		local canvas = self.categoryList and self.categoryList.CanvasSize.Y.Offset or 0
		if b.sidebar and canvas > b.sidebar.h - 8 + 0.5 then
			table.insert(problems, string.format("sidebar needs %d px for %d categories but has %.0f", canvas, #self._categories, b.sidebar.h - 8))
		end
		if b.sidebar and b.sidebar.w - 38 < 40 then
			table.insert(problems, "sidebar labels are too narrow")
		end
	end

	-- Text on screen must stay readable (11 px) and never oversized (15 px).
	local function shown(item)
		local node = item
		while node and node ~= self.gui do
			local visible = true
			pcall(function()
				visible = node.Visible
			end)
			if visible == false then
				return false
			end
			node = node.Parent
		end
		return true
	end
	local okList, list = pcall(function()
		return self.gui:GetDescendants()
	end)
	if okList and list then
		for _, item in ipairs(list) do
			local isText = false
			pcall(function()
				isText = item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox")
			end)
			local caption = tostring(item.Text or "")
			if isText and shown(item) and caption ~= "" then
				local px = (tonumber(item.TextSize) or 0) * scale
				if px < 11 - 0.01 or px > 15 + 0.01 then
					table.insert(problems, string.format("text '%s' is %.1f px on screen", tostring(item.Text), px))
				end
			end
		end
	end

	self._fitFactor = previousFit
	Metrics._vpOverride = previous
	pcall(function()
		self:_applyLayout()
	end)

	print(string.format("[FightSchoolUI] Phone %s %dx%d: scale %.3f, window %.0fx%.0f, %d problems", mode, Util.round(vp.X), Util.round(vp.Y), scale, winW, winH, #problems))
	for _, message in ipairs(problems) do
		print("  ! " .. message)
	end
	self._lastPhoneCheck = problems
	return problems
end

function Window:_selfCheck()
	for _, size in ipairs({ { 1280, 591 }, { 1920, 1080 }, { 1024, 768 }, { 375, 667 }, { 844, 390 } }) do
		self:CheckOverlaps(Vector2.new(size[1], size[2]))
	end
	if self._mode == "portrait" then
		for _, size in ipairs({ { 390, 844 }, { 393, 852 }, { 375, 667 }, { 320, 568 }, { 1170, 2532 } }) do
			self:CheckPhoneFit(Vector2.new(size[1], size[2]))
		end
	elseif self._mode == "landscape" then
		for _, size in ipairs({ { 844, 390 }, { 852, 393 }, { 667, 375 }, { 2532, 1170 } }) do
			self:CheckPhoneFit(Vector2.new(size[1], size[2]))
		end
	end
end

-- ==========================================================================
-- Destroy and the public API
-- ==========================================================================

function Window:Destroy()
	if self._dead then
		return
	end
	self._dead = true
	self:_saveLayout()
	self:_closePopup()
	for _, conn in ipairs(self._conns) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	self._conns = {}
	if self.blur then
		pcall(function()
			self.blur:Destroy()
		end)
		self.blur = nil
	end
	if self.gui then
		pcall(function()
			self.gui:Destroy()
		end)
		self.gui = nil
	end
	if self.chevronGui then
		pcall(function()
			self.chevronGui:Destroy()
		end)
		self.chevronGui = nil
	end
	if rawget(ENV, "FightSchoolUI") == self then
		ENV.FightSchoolUI = nil
	end
end

function Window:_shutdown()
	if self._dead then
		return
	end
	self:Log("Hub unloaded", "warn")
	if type(self._unload) == "function" then
		local ok, err = pcall(self._unload)
		if not ok then
			warnErr("Unload", err)
		end
	end
	self:Destroy()
end

local Hub = {}
Hub.__index = Hub
Hub.Version = VERSION
Hub.Util = Util
Hub.PropertyErrors = Util.PropertyErrors

function Hub:CreateWindow(opts)
	opts = opts or {}
	local win = setmetatable({}, Window)
	-- Roblox stacks the cards unless the caller asks for the old manual path.
	win._auto = tostring(opts.Layout or "auto") ~= "manual"
	win:_init(opts)
	win.Config = Config.new(win)
	win:Log("FIAS HUB " .. tostring(win.Version) .. " ready", "success")
	win:_selfCheck()
	ENV.FightSchoolUI = win
	return win
end

function Window:SetCategory(name)
	self:_selectCategory(name)
end

function Window:GetActiveCategory()
	if self._active then
		return self._active.Name
	end
	return nil
end

ENV.FightSchoolUI_Library = Hub
return Hub
