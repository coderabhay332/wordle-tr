import '../core/constants.dart';
import 'save_manager.dart';

class PendingReward {
  const PendingReward({required this.id, required this.coins, required this.title});
  final String id;
  final int coins;
  final String title;
}

class LeaderboardEntry {
  const LeaderboardEntry(this.rank, this.username, this.score);
  final int rank;
  final String username;
  final int score;
}

class TournamentInfo {
  const TournamentInfo(this.id, this.title, this.endsAt);
  final String id;
  final String title;
  final DateTime endsAt;
}

/// INTEGRATION POINT: Nakama backend.
///
/// Replace [MockNakamaService] with an HTTP implementation that calls
/// [NakamaEndpoints] (`/v2/leaderboard/{id}`, `/v2/tournament`,
/// `/pending-rewards`, `/players/ack-rewards`) once a server is available.
abstract class NakamaService {
  Future<List<LeaderboardEntry>> getLeaderboard(String leaderboardId);
  Future<List<TournamentInfo>> listTournaments();
  Future<List<PendingReward>> getPendingRewards();
  Future<void> ackRewards(List<String> rewardIds);
}

/// Offline stand-in: serves one daily login reward per calendar day.
class MockNakamaService implements NakamaService {
  MockNakamaService(this._save, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final SaveManager _save;
  final DateTime Function() _clock;

  @override
  Future<List<LeaderboardEntry>> getLeaderboard(String leaderboardId) async =>
      const [];

  @override
  Future<List<TournamentInfo>> listTournaments() async => const [];

  @override
  Future<List<PendingReward>> getPendingRewards() async {
    final today = dateKey(_clock());
    if (_save.lastRewardDate == today) return const [];
    return [
      PendingReward(
        id: 'daily-$today',
        coins: GameConstants.dailyLoginReward,
        title: 'Günlük ödül',
      ),
    ];
  }

  @override
  Future<void> ackRewards(List<String> rewardIds) async {
    if (rewardIds.isEmpty) return;
    await _save.setLastRewardDate(dateKey(_clock()));
  }
}
