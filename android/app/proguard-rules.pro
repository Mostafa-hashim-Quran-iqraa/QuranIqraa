# WorkManager's database and mergers are made by their names. Room 2.6.1 keeps
# the class and not its constructor, and the app would crash as it starts.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class * extends androidx.work.InputMerger { <init>(); }

# PlayerRest.kt finds it by its name.
-keepclassmembers class com.ryanheise.audioservice.AudioService {
    android.os.PowerManager$WakeLock wakeLock;
    static com.ryanheise.audioservice.AudioService instance;
}
