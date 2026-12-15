-- Robux purchases (wiki/concepts/coin-store.md, wiki/concepts/shop.md). Developer products: the Coin Shop's packs
-- (Config.CoinPacks, since 2026-12-12), and since 2026-12-14 the potions (Config.Boosts) and the bundles (Config.Bundles).
-- Roblox calls MarketplaceService.ProcessReceipt on the buyer's server for each purchase, and again (on this server or a
-- later one) until it hears PurchaseGranted: this pays what the product id names through
-- ProgressionService.grantProduct, which says yes only once the purchase and its id are saved, so a purchase is paid
-- exactly once. The experience must have only this one ProcessReceipt.
--
-- Game passes (Config.Passes, since 2026-12-14) are Roblox's to keep: on joining each pass is asked of Roblox
-- (UserOwnsGamePassAsync) and a purchase made in the game is heard (PromptGamePassPurchaseFinished); the server tells
-- ProgressionService which ones the player owns, and their perks follow from there. Nothing about a pass is saved.
--
-- A product or pass whose id is still 0 (not made on Roblox yet) shows in the shop; in Studio buying it grants it as
-- Roblox's test purchase would (a pass for that playtest only); on a live server the shop says "Coming soon!".
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local Progression = require(script.Parent.ProgressionService)

local Store = {}

-- The product a developer product id names: { kind = "pack" | "boost" | "bundle", entry }, or nil.
local function productOf(productId)
	local entry = Config.coinPack(productId)
	if entry then
		return { kind = "pack", entry = entry }
	end
	entry = Config.boost(productId)
	if entry then
		return { kind = "boost", entry = entry }
	end
	entry = Config.bundle(productId)
	if entry then
		return { kind = "bundle", entry = entry }
	end
	return nil
end

local function process(receipt)
	local product = productOf(receipt.ProductId)
	if not product then
		warn(string.format("[Spellsmith] a purchase of product %s, which is in none of Config's products: not paid", tostring(receipt.ProductId)))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- left: paid when they next join
	end
	local ok, paid = pcall(Progression.grantProduct, player, tostring(receipt.PurchaseId), product)
	if not ok then
		warn("[Spellsmith] " .. product.kind .. " " .. product.entry.id .. " for " .. player.Name .. ": " .. tostring(paid))
	end
	return if ok and paid then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Asks Roblox which passes the player owns (made passes only), once their progress has loaded.
local function checkPasses(player)
	for _ = 1, 60 do
		if Progression.get(player) or not player.Parent then
			break
		end
		task.wait(0.25)
	end
	for _, pass in ipairs(Config.Passes) do
		if pass.passId ~= 0 and player.Parent then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.passId)
			if ok and owns then
				Progression.setPass(player, pass.id, true)
			elseif not ok then
				warn("[Spellsmith] could not check pass " .. pass.id .. " for " .. player.Name .. ": " .. tostring(owns))
			end
		end
	end
end

function Store.start()
	MarketplaceService.ProcessReceipt = process
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local pass = purchased and Config.pass(passId)
		if pass then
			Progression.setPass(player, pass.id, true)
			game:GetService("ReplicatedStorage").Spellsmith.Remotes.Fx:FireClient(player, "purchased", { pass = pass.id })
		end
	end)
	Players.PlayerAdded:Connect(function(player)
		task.spawn(checkPasses, player)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(checkPasses, player)
	end
end

-- Studio only (Main refuses it elsewhere): something whose product is not made yet is paid as Roblox's free test
-- purchase would be, through the same grant, so the shop can be tried before the products exist. kind: "pack",
-- "boost", "bundle" or "pass"; purchaseId, optional, stands in for Roblox's (a check sends one twice).
function Store.studioTest(player, kind, id, purchaseId)
	if kind == "pass" then
		local pass = type(id) == "string" and Config.pass(id)
		if pass then
			Progression.setPass(player, pass.id, true)
			game:GetService("ReplicatedStorage").Spellsmith.Remotes.Fx:FireClient(player, "purchased", { pass = pass.id })
		end
		return
	end
	local entry = type(id) == "string" and (if kind == "boost" then Config.boost(id) elseif kind == "bundle" then Config.bundle(id) else Config.coinPack(id))
	if entry then
		local pid = if type(purchaseId) == "string" and #purchaseId <= 40 then purchaseId else HttpService:GenerateGUID(false)
		Progression.grantProduct(player, "studio-" .. pid, { kind = if kind == "boost" or kind == "bundle" then kind else "pack", entry = entry })
	end
end

return Store
