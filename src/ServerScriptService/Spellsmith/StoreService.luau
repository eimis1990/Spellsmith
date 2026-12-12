-- The Coin Shop's Robux purchases (wiki/concepts/coin-store.md, since 2026-12-12). Every coin pack in Config.CoinPacks
-- is a developer product of this experience. Roblox calls MarketplaceService.ProcessReceipt on the buyer's server for
-- each purchase, and again (on this server or a later one) until it hears PurchaseGranted: this pays the pack the
-- product id names through ProgressionService.grantPack, which says yes only once the coins and the purchase id are
-- saved, so a purchase is paid exactly once. The experience must have only this one ProcessReceipt.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local Progression = require(script.Parent.ProgressionService)

local Store = {}

local function process(receipt)
	local coinPack = Config.coinPack(receipt.ProductId)
	if not coinPack then
		warn(string.format("[Spellsmith] a purchase of product %s, which is no coin pack in Config.CoinPacks: not paid", tostring(receipt.ProductId)))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- left: paid when they next join
	end
	local ok, paid = pcall(Progression.grantPack, player, tostring(receipt.PurchaseId), coinPack)
	if not ok then
		warn("[Spellsmith] coin pack " .. coinPack.id .. " for " .. player.Name .. ": " .. tostring(paid))
	end
	return if ok and paid then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

function Store.start()
	MarketplaceService.ProcessReceipt = process
end

-- Studio only (Main refuses it elsewhere): a pack whose product is not made yet (productId 0) is paid as Roblox's free
-- test purchase would be, through the same grant, so the shop can be tried before the products exist. purchaseId,
-- optional, stands in for Roblox's (a check sends one twice); a fresh one otherwise.
function Store.studioTest(player, packId, purchaseId)
	local coinPack = type(packId) == "string" and Config.coinPack(packId)
	if coinPack then
		local id = if type(purchaseId) == "string" and #purchaseId <= 40 then purchaseId else HttpService:GenerateGUID(false)
		Progression.grantPack(player, "studio-" .. id, coinPack)
	end
end

return Store
