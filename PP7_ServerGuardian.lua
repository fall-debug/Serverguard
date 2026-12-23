--// PP7 // SERVER GUARDIAN & CHAT ALERT v1.0
--// Dev Team: Casper (Lead) & Gemini (Co-Dev) // FALL-DEBUG

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

--// Konfigurasi Batas Deteksi (Bisa disesuaikan)
local CONFIG = {
    MaxWalkSpeed = 32,       -- Batas wajar WalkSpeed (Normal: 16)
    MaxJumpPower = 75,       -- Batas wajar JumpPower (Normal: 50)
    MaxSpinVelocity = 45,    -- Deteksi Fling / Spin Aura
    ScanInterval = 1.5,      -- Jeda scan (detik) agar ringan di HP
    ChatCooldown = 10        -- Jeda anti-spam chat alert
}

local DetectedScripters = {} -- Menyimpan [UserId] = {Name = "", Reason = ""}
local LastAlertTime = 0
local LastDetectedName = nil
local LastDetectedReason = nil

--// Fungsi Kirim Chat Publik (Support Chat Baru & Lama)
local function SendPublicAlert(message)
    if tick() - LastAlertTime < CONFIG.ChatCooldown then return end
    LastAlertTime = tick()

    pcall(function()
        if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
            local generalChannel = TextChatService:FindFirstChild("TextChannels") and TextChatService.TextChannels:FindFirstChild("RBXGeneral")
            if generalChannel then
                generalChannel:SendAsync(message)
            end
        else
            local sayEvent = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents") and ReplicatedStorage.DefaultChatSystemChatEvents:FindFirstChild("SayMessageRequest")
            if sayEvent then
                sayEvent:FireServer(message, "All")
            end
        end
    end)
end

--// Fungsi Highlight Target Merah (Khusus Terduga Scripter)
local function MarkTarget(character)
    if not character or character:FindFirstChild("PP7_TargetMark") then return end
    local hl = Instance.new("Highlight")
    hl.Name = "PP7_TargetMark"
    hl.FillColor = Color3.fromRGB(180, 15, 25)
    hl.OutlineColor = Color3.fromRGB(255, 60, 60)
    hl.FillTransparency = 0.65
    hl.OutlineTransparency = 0.1
    hl.Parent = character
end

--// UI Minimalis Tema Rockylab / Manhunt 2 (Posisi Kiri Bawah agar tidak bentrok)
local ParentGui = (gethui and gethui()) or CoreGui
if ParentGui:FindFirstChild("PP7_GuardianHUD") then
    ParentGui.PP7_GuardianHUD:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "PP7_GuardianHUD"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = ParentGui

local MainFrame = Instance.new("Frame")
MainFrame.Name = "AlertBox"
MainFrame.Size = UDim2.new(0, 235, 0, 92)
MainFrame.Position = UDim2.new(0, 14, 1, -110) -- Pojok kiri bawah aman dari tombol jump/joystick
MainFrame.BackgroundColor3 = Color3.fromRGB(14, 14, 16)
MainFrame.BackgroundTransparency = 0.15
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

local Stroke = Instance.new("UIStroke")
Stroke.Color = Color3.fromRGB(185, 20, 30)
Stroke.Thickness = 1.5
Stroke.Parent = MainFrame

local Header = Instance.new("TextLabel")
Header.Size = UDim2.new(1, -10, 0, 22)
Header.Position = UDim2.new(0, 8, 0, 2)
Header.BackgroundTransparency = 1
Header.Font = Enum.Font.Code
Header.Text = "PP7 // SERVER GUARDIAN [ACTIVE]"
Header.TextColor3 = Color3.fromRGB(235, 45, 55)
Header.TextSize = 12
Header.TextXAlignment = Enum.TextXAlignment.Left
Header.Parent = MainFrame

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -16, 0, 34)
StatusLabel.Position = UDim2.new(0, 8, 0, 24)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Font = Enum.Font.Code
StatusLabel.Text = "Status: Memantau server...\nTerdeteksi: 0 scripter"
StatusLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
StatusLabel.TextSize = 11
StatusLabel.TextWrapped = true
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.TextYAlignment = Enum.TextYAlignment.Top
StatusLabel.Parent = MainFrame

local AlertBtn = Instance.new("TextButton")
AlertBtn.Size = UDim2.new(1, -16, 0, 24)
AlertBtn.Position = UDim2.new(0, 8, 0, 62)
AlertBtn.BackgroundColor3 = Color3.fromRGB(150, 18, 28)
AlertBtn.BorderSizePixel = 0
AlertBtn.Font = Enum.Font.Code
AlertBtn.Text = "[ KIRIM PERINGATAN KE SERVER ]"
AlertBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
AlertBtn.TextSize = 11
AlertBtn.Parent = MainFrame

AlertBtn.MouseButton1Click:Connect(function()
    if LastDetectedName then
        local msg = "[PP7 Guardian] Waspada! Terdeteksi aktivitas rusuh (" .. LastDetectedReason .. ") oleh: " .. LastDetectedName .. ". Harap jaga jarak!"
        SendPublicAlert(msg)
        AlertBtn.Text = "[ PERINGATAN TERKIRIM! ]"
        task.wait(2)
        AlertBtn.Text = "[ KIRIM PERINGATAN KE SERVER ]"
    else
        AlertBtn.Text = "[ SERVER MASIH AMAN ]"
        task.wait(1.5)
        AlertBtn.Text = "[ KIRIM PERINGATAN KE SERVER ]"
    end
end)

--// Loop Scanner Ringan
task.spawn(function()
    while task.wait(CONFIG.ScanInterval) do
        local count = 0
        for _ in pairs(DetectedScripters) do count += 1 end

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")

                if hum and hrp and hum.Health > 0 then
                    local reason = nil

                    if hum.WalkSpeed > CONFIG.MaxWalkSpeed then
                        reason = "SpeedHack (" .. math.floor(hum.WalkSpeed) .. ")"
                    elseif hum.JumpPower > CONFIG.MaxJumpPower and hum.UseJumpPower then
                        reason = "JumpHack (" .. math.floor(hum.JumpPower) .. ")"
                    elseif hrp.AssemblyAngularVelocity.Magnitude > CONFIG.MaxSpinVelocity then
                        reason = "Fling/Spin Aura"
                    end

                    if reason then
                        if not DetectedScripters[plr.UserId] then
                            count += 1
                        end
                        DetectedScripters[plr.UserId] = {Name = plr.Name, Reason = reason}
                        LastDetectedName = plr.Name
                        LastDetectedReason = reason
                        MarkTarget(plr.Character)

                        StatusLabel.Text = "TERDETEKSI: " .. plr.Name .. " [" .. reason .. "]\nTotal tercatat: " .. count .. " scripter"
                        StatusLabel.TextColor3 = Color3.fromRGB(255, 85, 85)
                    end
                end
            end
        end
    end
end)
