# 06 - 多人与社交系统

## 多人模式概述

方寸天地采用异步多人模式，玩家各自发展自己的城市，通过交易系统进行互动。这种设计允许玩家在自己的节奏下游戏，同时享受与其他玩家的经济互动。

### 设计原则

1. **异步优先**: 不要求玩家同时在线
2. **交易驱动**: 经济互动是多人核心
3. **公平竞争**: 防止作弊和不公平优势
4. **社交体验**: 提供轻量级社交功能

---

## 异步多人架构

### 系统架构

```
┌─────────────────────────────────────────────────────────┐
│                      云端服务器                          │
│  ┌─────────┐  ┌─────────┐  ┌─────────┐  ┌─────────┐   │
│  │ 用户数据 │  │ 交易系统 │  │ 市场数据 │  │ 排行榜  │   │
│  └─────────┘  └─────────┘  └─────────┘  └─────────┘   │
└─────────────────────────────────────────────────────────┘
        ↑              ↑              ↑              ↑
        │              │              │              │
   ┌────┴────┐    ┌────┴────┐   ┌────┴────┐   ┌────┴────┐
   │ 玩家 A  │    │ 玩家 B  │   │ 玩家 C  │   │ 玩家 D  │
   │ (iOS)   │    │(Android)│   │(Windows)│   │ (iOS)   │
   └─────────┘    └─────────┘   └─────────┘   └─────────┘
```

### 数据同步策略

```csharp
public class SyncManager
{
    // 同步频率
    public float SyncInterval = 30f;  // 30秒同步一次
    public float FullSyncInterval = 3600f;  // 1小时全量同步

    // 同步数据类型
    public enum SyncDataType
    {
        Resources,      // 资源数据
        Buildings,      // 建筑数据
        TradeOrders,    // 交易订单
        MarketData,     // 市场数据
        QuestProgress,  // 任务进度
        Achievements    // 成就
    }

    // 增量同步
    public async Task SyncChanges()
    {
        var changes = GetLocalChanges();
        if (changes.Count > 0)
        {
            await UploadChanges(changes);
            await DownloadUpdates();
        }
    }

    // 冲突解决
    public ConflictResolution ResolveConflict(LocalData local, ServerData server)
    {
        // 服务器数据优先（防止作弊）
        // 但保留玩家本地进度
        return new ConflictResolution
        {
            UseServerData = true,
            MergeProgress = true
        };
    }
}
```

### 离线处理

```csharp
public class OfflineManager
{
    // 离线时的资源产出
    public Dictionary<string, int> CalculateOfflineProduction(TimeSpan duration)
    {
        var production = new Dictionary<string, int>();

        foreach (var building in city.Buildings)
        {
            if (building.IsActive)
            {
                float hours = (float)duration.TotalHours;
                float efficiency = building.Efficiency * 0.5f; // 离线效率50%

                foreach (var output in building.OutputResources)
                {
                    int produced = (int)(output.Value * hours * efficiency);
                    if (production.ContainsKey(output.Key))
                        production[output.Key] += produced;
                    else
                        production[output.Key] = produced;
                }
            }
        }

        return production;
    }

    // 离线交易处理
    public void ProcessOfflineTrades(List<TradeOffer> pendingTrades)
    {
        foreach (var trade in pendingTrades)
        {
            if (trade.ExpiresAt < DateTime.Now)
            {
                trade.Status = TradeStatus.Expired;
            }
            else if (trade.Status == TradeStatus.Accepted)
            {
                ExecuteTrade(trade);
            }
        }
    }
}
```

---

## 交易协议系统

### 交易请求协议

```csharp
public class TradeProtocol
{
    // 交易请求
    public class TradeRequest
    {
        public string RequestId;
        public string SenderId;
        public string ReceiverId;
        public TradeOffer Offer;
        public DateTime Timestamp;
        public string Signature;  // 防篡改签名
    }

    // 交易响应
    public class TradeResponse
    {
        public string RequestId;
        public string ResponseId;
        public TradeStatus Status;
        public string Message;
        public DateTime Timestamp;
        public string Signature;
    }

    // 交易确认
    public class TradeConfirmation
    {
        public string TradeId;
        public string SenderConfirmation;
        public string ReceiverConfirmation;
        public DateTime CompletedAt;
    }
}
```

### 交易安全机制

```csharp
public class TradeSecurity
{
    // 验证交易合法性
    public bool ValidateTrade(TradeRequest request)
    {
        // 1. 验证签名
        if (!VerifySignature(request))
            return false;

        // 2. 验证资源充足
        if (!HasSufficientResources(request.SenderId, request.Offer.Offering))
            return false;

        // 3. 验证交易冷却
        if (IsInCooldown(request.SenderId))
            return false;

        // 4. 验证交易频率
        if (ExceedsTradeLimit(request.SenderId))
            return false;

        return true;
    }

    // 防止重复交易
    public bool IsDuplicateTrade(string requestId)
    {
        return processedTrades.Contains(requestId);
    }

    // 交易超时处理
    public void HandleTradeTimeout(TradeOffer offer)
    {
        if (offer.Status == TradeStatus.Pending
            && offer.ExpiresAt < DateTime.Now)
        {
            offer.Status = TradeStatus.Expired;
            // 退还锁定的资源
            RefundLockedResources(offer);
        }
    }
}
```

### 防作弊系统

```csharp
public class AntiCheatSystem
{
    // 服务器端验证
    public bool ValidateOnServer(GameAction action)
    {
        switch (action.Type)
        {
            case ActionType.Build:
                return ValidateBuild(action);
            case ActionType.Trade:
                return ValidateTrade(action);
            case ActionType.Collect:
                return ValidateCollection(action);
            default:
                return false;
        }
    }

    // 资源验证
    public bool ValidateResources(string playerId, Dictionary<string, int> resources)
    {
        var serverData = GetPlayerData(playerId);
        foreach (var resource in resources)
        {
            if (serverData.Resources[resource.Key] < resource.Value)
                return false;
        }
        return true;
    }

    // 行为异常检测
    public bool DetectAnomaly(PlayerAction action)
    {
        // 检测异常快速操作
        if (action.TimeSinceLastAction < MIN_ACTION_INTERVAL)
            return true;

        // 检测异常资源增长
        if (action.ResourceGain > MAX_NORMAL_GAIN)
            return true;

        // 检测异常交易模式
        if (IsUnusualTradePattern(action))
            return true;

        return false;
    }
}
```

---

## 排行榜系统

### 排行榜类型

```csharp
public enum LeaderboardType
{
    CityLevel,          // 城市等级
    Population,         // 人口数量
    Wealth,             // 财富总值
    TradeVolume,        // 交易量
    Buildings,          // 建筑数量
    Achievements,       // 成就点数
    WeeklyTrade,        // 每周交易量
    WeeklyProduction    // 每周产量
}
```

### 排行榜数据结构

```csharp
public class Leaderboard
{
    public LeaderboardType Type;
    public List<LeaderboardEntry> Entries;
    public DateTime LastUpdated;
    public TimeSpan UpdateInterval;
}

public class LeaderboardEntry
{
    public int Rank;
    public string PlayerId;
    public string PlayerName;
    public string CityName;
    public long Score;
    public DateTime LastActive;
}

public class LeaderboardManager
{
    public async Task<Leaderboard> GetLeaderboard(LeaderboardType type, int page = 0)
    {
        // 从服务器获取排行榜
        var data = await FetchFromServer(type, page);
        return ParseLeaderboard(data);
    }

    public async Task<int> GetPlayerRank(string playerId, LeaderboardType type)
    {
        // 获取玩家排名
        return await FetchPlayerRank(playerId, type);
    }

    public async Task UpdateScore(string playerId, LeaderboardType type, long score)
    {
        // 更新玩家分数
        await UploadScore(playerId, type, score);
    }
}
```

### 排行榜奖励

```csharp
public class LeaderboardReward
{
    public LeaderboardType Type;
    public List<RewardTier> Tiers;

    public class RewardTier
    {
        public int MinRank;
        public int MaxRank;
        public Reward Reward;
    }
}

// 示例：每周交易排行榜奖励
var weeklyTradeRewards = new LeaderboardReward
{
    Type = LeaderboardType.WeeklyTrade,
    Tiers = new List<RewardTier>
    {
        new RewardTier
        {
            MinRank = 1,
            MaxRank = 1,
            Reward = new Reward { Gold = 10000, Title = "交易之王" }
        },
        new RewardTier
        {
            MinRank = 2,
            MaxRank = 10,
            Reward = new Reward { Gold = 5000, Title = "交易精英" }
        },
        new RewardTier
        {
            MinRank = 11,
            MaxRank = 100,
            Reward = new Reward { Gold = 1000 }
        }
    }
};
```

---

## 社交功能

### 好友系统

```csharp
public class FriendSystem
{
    public List<Friend> Friends;
    public List<FriendRequest> PendingRequests;

    public void SendFriendRequest(string targetPlayerId)
    {
        var request = new FriendRequest
        {
            SenderId = CurrentPlayerId,
            ReceiverId = targetPlayerId,
            SentAt = DateTime.Now,
            Status = RequestStatus.Pending
        };

        SendToServer(request);
    }

    public void AcceptFriendRequest(string requestId)
    {
        var request = GetRequest(requestId);
        if (request != null)
        {
            request.Status = RequestStatus.Accepted;
            AddFriend(request.SenderId);
            NotifySender(request.SenderId);
        }
    }

    public void RemoveFriend(string friendId)
    {
        Friends.RemoveAll(f => f.Id == friendId);
        SyncFriends();
    }
}

public class Friend
{
    public string Id;
    public string Name;
    public string CityName;
    public int CityLevel;
    public DateTime LastOnline;
    public bool IsOnline;
}
```

### 联盟系统

```csharp
public class Alliance
{
    public string Id;
    public string Name;
    public string Description;
    public string LeaderId;
    public List<string> MemberIds;
    public int MaxMembers;
    public DateTime CreatedAt;

    // 联盟等级
    public int Level;
    public int Experience;

    // 联盟功能
    public AllianceBulletin Bulletin;
    public AllianceTrade Trade;
    public AllianceWar War;
}

public class AllianceManager
{
    public void CreateAlliance(string name, string description)
    {
        var alliance = new Alliance
        {
            Id = GenerateId(),
            Name = name,
            Description = description,
            LeaderId = CurrentPlayerId,
            MemberIds = new List<string> { CurrentPlayerId },
            MaxMembers = 20,
            CreatedAt = DateTime.Now,
            Level = 1,
            Experience = 0
        };

        SaveAlliance(alliance);
    }

    public void InvitePlayer(string allianceId, string playerId)
    {
        var alliance = GetAlliance(allianceId);
        if (alliance.MemberIds.Count < alliance.MaxMembers)
        {
            SendInvitation(allianceId, playerId);
        }
    }

    public void JoinAlliance(string allianceId)
    {
        var alliance = GetAlliance(allianceId);
        if (!alliance.MemberIds.Contains(CurrentPlayerId))
        {
            alliance.MemberIds.Add(CurrentPlayerId);
            SaveAlliance(alliance);
        }
    }
}
```

### 联盟贸易

```csharp
public class AllianceTrade
{
    // 联盟内部交易（无手续费）
    public void InternalTrade(string senderId, string receiverId,
        Dictionary<string, int> resources)
    {
        // 验证联盟成员
        if (!AreInSameAlliance(senderId, receiverId))
            throw new Exception("Not in same alliance");

        // 执行交易（无手续费）
        ExecuteTrade(senderId, receiverId, resources, taxRate: 0);
    }

    // 联盟仓库
    public class AllianceWarehouse
    {
        public Dictionary<string, int> Resources;

        public void Donate(string playerId, Dictionary<string, int> resources)
        {
            // 玩家向联盟仓库捐赠
            RemoveFromPlayer(playerId, resources);
            AddToWarehouse(resources);
            AddContributionPoints(playerId, resources);
        }

        public void Request(string playerId, Dictionary<string, int> resources)
        {
            // 玩家从联盟仓库请求
            if (HasEnoughResources(resources))
            {
                RemoveFromWarehouse(resources);
                AddToPlayer(playerId, resources);
            }
        }
    }
}
```

---

## 聊天系统

```csharp
public class ChatSystem
{
    public enum ChatChannel
    {
        Global,     // 全局频道
        Alliance,   // 联盟频道
        Private,    // 私聊
        Trade       // 交易频道
    }

    public class ChatMessage
    {
        public string Id;
        public string SenderId;
        public string SenderName;
        public ChatChannel Channel;
        public string Content;
        public DateTime Timestamp;
    }

    public async Task SendMessage(ChatChannel channel, string content)
    {
        var message = new ChatMessage
        {
            Id = GenerateId(),
            SenderId = CurrentPlayerId,
            SenderName = CurrentPlayerName,
            Channel = channel,
            Content = content,
            Timestamp = DateTime.Now
        };

        await SendToServer(message);
    }

    public async Task<List<ChatMessage>> GetMessages(ChatChannel channel, int limit = 50)
    {
        return await FetchMessages(channel, limit);
    }
}
```

---

## 通知系统

```csharp
public class NotificationSystem
{
    public enum NotificationType
    {
        TradeOffer,         // 交易邀请
        TradeCompleted,     // 交易完成
        TradeExpired,       // 交易过期
        FriendRequest,      // 好友请求
        AllianceInvite,     // 联盟邀请
        Achievement,        // 成就达成
        QuestComplete,      // 任务完成
        BuildingComplete,   // 建筑完成
        MarketAlert,        // 市场提醒
        SystemMessage       // 系统消息
    }

    public class Notification
    {
        public string Id;
        public NotificationType Type;
        public string Title;
        public string Message;
        public DateTime CreatedAt;
        public bool IsRead;
        public Dictionary<string, string> Data;  // 附加数据
    }

    public void SendNotification(string playerId, Notification notification)
    {
        // 保存通知
        SaveNotification(playerId, notification);

        // 推送通知（如果在线）
        if (IsPlayerOnline(playerId))
        {
            PushNotification(playerId, notification);
        }
        // 发送推送通知（如果离线）
        else
        {
            SendPushNotification(playerId, notification);
        }
    }

    // 市场提醒
    public void SetMarketAlert(string resourceId, float targetPrice, AlertType type)
    {
        var alert = new MarketAlert
        {
            ResourceId = resourceId,
            TargetPrice = targetPrice,
            Type = type,  // Above 或 Below
            PlayerId = CurrentPlayerId
        };

        marketAlerts.Add(alert);
    }
}
```

---

## 系统间接口

### 多人系统 ↔ 交易系统

```csharp
public interface IMultiplayerTrade
{
    Task<TradeOffer> CreateTradeOffer(string receiverId,
        Dictionary<string, int> offering, Dictionary<string, int> requesting);
    Task RespondToTrade(string offerId, TradeStatus response);
    Task<List<TradeOffer>> GetPendingTrades();
    Task CancelTrade(string offerId);
}
```

### 社交系统 ↔ 网络系统

```csharp
public interface ISocialNetwork
{
    Task<List<Friend>> GetFriends();
    Task SendFriendRequest(string playerId);
    Task<List<Alliance>> GetAlliances();
    Task JoinAlliance(string allianceId);
}
```

### 排行榜 ↔ 用户系统

```csharp
public interface ILeaderboardUser
{
    Task<Leaderboard> GetLeaderboard(LeaderboardType type);
    Task<int> GetMyRank(LeaderboardType type);
    Task UpdateMyScore(LeaderboardType type, long score);
}
```
