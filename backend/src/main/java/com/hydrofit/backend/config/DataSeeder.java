package com.hydrofit.backend.config;

import com.hydrofit.backend.model.Admin;
import com.hydrofit.backend.model.AppUser;
import com.hydrofit.backend.model.DailyGoalHistory;
import com.hydrofit.backend.model.ExerciseEntity;
import com.hydrofit.backend.model.WaterHistory;
import com.hydrofit.backend.model.WeeklySchedule;
import com.hydrofit.backend.model.WeeklyScheduleExercise;
import com.hydrofit.backend.repository.AdminRepository;
import com.hydrofit.backend.repository.AppUserRepository;
import com.hydrofit.backend.repository.DailyGoalHistoryRepository;
import com.hydrofit.backend.repository.ExerciseRepository;
import com.hydrofit.backend.repository.WaterHistoryRepository;
import com.hydrofit.backend.repository.WeeklyScheduleRepository;
import org.springframework.boot.CommandLineRunner;
import org.springframework.stereotype.Component;

import java.time.DayOfWeek;
import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.time.temporal.TemporalAdjusters;
import java.util.ArrayList;
import java.util.List;

@Component
public class DataSeeder implements CommandLineRunner {

    private final AppUserRepository userRepository;
    private final AdminRepository adminRepository;
    private final ExerciseRepository exerciseRepository;
    private final WeeklyScheduleRepository scheduleRepository;
    private final WaterHistoryRepository waterHistoryRepository;
    private final DailyGoalHistoryRepository dailyGoalHistoryRepository;

    public DataSeeder(
            AppUserRepository userRepository,
            AdminRepository adminRepository,
            ExerciseRepository exerciseRepository,
            WeeklyScheduleRepository scheduleRepository,
            WaterHistoryRepository waterHistoryRepository,
            DailyGoalHistoryRepository dailyGoalHistoryRepository
    ) {
        this.userRepository = userRepository;
        this.adminRepository = adminRepository;
        this.exerciseRepository = exerciseRepository;
        this.scheduleRepository = scheduleRepository;
        this.waterHistoryRepository = waterHistoryRepository;
        this.dailyGoalHistoryRepository = dailyGoalHistoryRepository;
    }

    @Override
    public void run(String... args) {
        List<AppUser> users = seedUsers();
        List<Admin> admins = seedAdmins();
        List<ExerciseEntity> exercises = seedExercises(admins);
        List<WeeklySchedule> schedules = seedWeeklySchedules(users, admins, exercises);
        seedWaterHistory(users, admins);
        seedDailyGoalHistory(users, admins, schedules);
    }

    private List<AppUser> seedUsers() {
        if (userRepository.count() >= 20) {
            return userRepository.findAll();
        }

        String[][] samples = {
                {"member@hydrofit.com", "123456", "Alex Rivera", "+84 901-110-001", "Muscle Gain", "HydroFit Pro", "178", "75.5", "25", "Male"},
                {"linh.nguyen@hydrofit.com", "123456", "Nguyen Thuy Linh", "+84 901-110-002", "Fat Loss", "VIP", "162", "54.0", "23", "Female"},
                {"minh.tran@hydrofit.com", "123456", "Tran Quang Minh", "+84 901-110-003", "Strength & Power", "HydroFit Pro", "175", "78.0", "28", "Male"},
                {"anh.le@hydrofit.com", "123456", "Le Hoang Anh", "+84 901-110-004", "Endurance", "Standard", "170", "64.0", "24", "Male"},
                {"huong.pham@hydrofit.com", "123456", "Pham Thu Huong", "+84 901-110-005", "Flexibility & Mobility", "Standard", "160", "51.5", "26", "Female"},
                {"duc.vo@hydrofit.com", "123456", "Vo Minh Duc", "+84 901-110-006", "Muscle Gain", "VIP", "181", "82.0", "29", "Male"},
                {"trang.bui@hydrofit.com", "123456", "Bui Huyen Trang", "+84 901-110-007", "General Fitness", "HydroFit Pro", "165", "56.0", "22", "Female"},
                {"khang.do@hydrofit.com", "123456", "Do Gia Khang", "+84 901-110-008", "Fat Loss", "Standard", "173", "84.5", "31", "Male"},
                {"vy.hoang@hydrofit.com", "123456", "Hoang Khanh Vy", "+84 901-110-009", "Endurance", "HydroFit Pro", "163", "53.0", "21", "Female"},
                {"nam.ngo@hydrofit.com", "123456", "Ngo Hai Nam", "+84 901-110-010", "Strength & Power", "VIP", "179", "80.0", "27", "Male"},
                {"mai.dang@hydrofit.com", "123456", "Dang Ngoc Mai", "+84 901-110-011", "General Fitness", "Standard", "158", "49.5", "25", "Female"},
                {"tuan.ly@hydrofit.com", "123456", "Ly Anh Tuan", "+84 901-110-012", "Muscle Gain", "HydroFit Pro", "176", "71.0", "26", "Male"},
                {"ngoc.vu@hydrofit.com", "123456", "Vu Bao Ngoc", "+84 901-110-013", "Fat Loss", "Standard", "164", "61.0", "30", "Female"},
                {"hung.dinh@hydrofit.com", "123456", "Dinh Van Hung", "+84 901-110-014", "Strength & Power", "VIP", "183", "88.0", "33", "Male"},
                {"thao.duong@hydrofit.com", "123456", "Duong Phuong Thao", "+84 901-110-015", "Flexibility & Mobility", "HydroFit Pro", "161", "52.0", "24", "Female"},
                {"phat.truong@hydrofit.com", "123456", "Truong Tan Phat", "+84 901-110-016", "Endurance", "Standard", "174", "68.5", "27", "Male"},
                {"yen.phan@hydrofit.com", "123456", "Phan Hai Yen", "+84 901-110-017", "General Fitness", "Standard", "166", "57.5", "28", "Female"},
                {"long.ho@hydrofit.com", "123456", "Ho Thanh Long", "+84 901-110-018", "Muscle Gain", "VIP", "177", "74.0", "23", "Male"},
                {"chi.cao@hydrofit.com", "123456", "Cao Linh Chi", "+84 901-110-019", "Fat Loss", "HydroFit Pro", "159", "55.0", "29", "Female"},
                {"son.nguyen@hydrofit.com", "123456", "Nguyen Thai Son", "+84 901-110-020", "Strength & Power", "Standard", "172", "73.5", "32", "Male"}
        };

        List<AppUser> list = new ArrayList<>();
        for (String[] row : samples) {
            if (userRepository.existsByEmailIgnoreCase(row[0])) {
                continue;
            }
            AppUser u = new AppUser();
            u.setEmail(row[0]);
            u.setPassword(row[1]);
            u.setFullName(row[2]);
            u.setPhone(row[3]);
            u.setFitnessGoal(row[4]);
            u.setMembershipTier(row[5]);
            u.setHeightCm(Double.parseDouble(row[6]));
            u.setWeightKg(Double.parseDouble(row[7]));
            u.setAge(Integer.parseInt(row[8]));
            u.setGender(row[9]);
            u.recalculateWaterTarget();
            u.setRole("USER");
            u.setActive(true);
            list.add(u);
        }
        if (!list.isEmpty()) {
            userRepository.saveAll(list);
        }
        return userRepository.findAll();
    }

    private List<Admin> seedAdmins() {
        if (adminRepository.count() >= 20) {
            return adminRepository.findAll();
        }

        String[][] samples = {
                {"admin@hydrofit.com", "admin123", "HydroFit Super Admin", "+84 909-000-001", "SUPER_ADMIN", "System & Exercise Curation", "176", "74.0", "29", "Male"},
                {"admin.quang@hydrofit.com", "admin123", "Nguyen Vinh Quang", "+84 909-000-002", "ADMIN", "Exercise Curation", "174", "70.0", "26", "Male"},
                {"admin.huy@hydrofit.com", "admin123", "Tran Quoc Huy", "+84 909-000-003", "ADMIN", "Member Operations", "178", "76.5", "31", "Male"},
                {"admin.lan@hydrofit.com", "admin123", "Le Ngoc Lan", "+84 909-000-004", "COACH_ADMIN", "Strength Training", "165", "56.0", "27", "Female"},
                {"admin.khoa@hydrofit.com", "admin123", "Pham Dang Khoa", "+84 909-000-005", "COACH_ADMIN", "Cardio & HIIT", "172", "68.0", "25", "Male"},
                {"admin.vy@hydrofit.com", "admin123", "Vo Tuong Vy", "+84 909-000-006", "ADMIN", "Hydration & Wellness", "161", "52.0", "24", "Female"},
                {"admin.tri@hydrofit.com", "admin123", "Bui Minh Tri", "+84 909-000-007", "COACH_ADMIN", "Mobility & Core", "179", "79.0", "30", "Male"},
                {"admin.nhi@hydrofit.com", "admin123", "Do Yen Nhi", "+84 909-000-008", "ADMIN", "Member Support", "163", "53.5", "25", "Female"},
                {"admin.loc@hydrofit.com", "admin123", "Hoang Tan Loc", "+84 909-000-009", "COACH_ADMIN", "Gym Equipment", "180", "83.0", "34", "Male"},
                {"admin.tram@hydrofit.com", "admin123", "Ngo Bich Tram", "+84 909-000-010", "ADMIN", "Content Review", "164", "55.0", "28", "Female"},
                {"admin.tai@hydrofit.com", "admin123", "Dang Huu Tai", "+84 909-000-011", "COACH_ADMIN", "Bodyweight Programs", "175", "71.5", "27", "Male"},
                {"admin.my@hydrofit.com", "admin123", "Ly Tra My", "+84 909-000-012", "ADMIN", "Quality Assurance", "160", "50.0", "23", "Female"},
                {"admin.bao@hydrofit.com", "admin123", "Vu Gia Bao", "+84 909-000-013", "COACH_ADMIN", "Powerlifting", "182", "87.0", "32", "Male"},
                {"admin.hang@hydrofit.com", "admin123", "Dinh Thu Hang", "+84 909-000-014", "ADMIN", "Schedule Analytics", "166", "57.0", "29", "Female"},
                {"admin.kien@hydrofit.com", "admin123", "Duong Trung Kien", "+84 909-000-015", "COACH_ADMIN", "Functional Fitness", "177", "75.0", "28", "Male"},
                {"admin.phuong@hydrofit.com", "admin123", "Truong Ha Phuong", "+84 909-000-016", "ADMIN", "Member Onboarding", "162", "54.0", "26", "Female"},
                {"admin.dat@hydrofit.com", "admin123", "Phan Thanh Dat", "+84 909-000-017", "COACH_ADMIN", "Calisthenics", "173", "67.0", "24", "Male"},
                {"admin.chau@hydrofit.com", "admin123", "Ho Minh Chau", "+84 909-000-018", "ADMIN", "Media Library", "165", "55.5", "27", "Female"},
                {"admin.hieu@hydrofit.com", "admin123", "Cao Minh Hieu", "+84 909-000-019", "COACH_ADMIN", "Endurance Coaching", "176", "72.0", "31", "Male"},
                {"admin.tien@hydrofit.com", "admin123", "Nguyen Thuy Tien", "+84 909-000-020", "ADMIN", "Facility Operations", "163", "54.5", "25", "Female"}
        };

        List<Admin> list = new ArrayList<>();
        for (String[] row : samples) {
            if (adminRepository.existsByEmailIgnoreCase(row[0])) {
                continue;
            }
            Admin a = new Admin();
            a.setEmail(row[0]);
            a.setPassword(row[1]);
            a.setFullName(row[2]);
            a.setPhone(row[3]);
            a.setRole(row[4]);
            a.setDepartment(row[5]);
            a.setHeightCm(Double.parseDouble(row[6]));
            a.setWeightKg(Double.parseDouble(row[7]));
            a.setAge(Integer.parseInt(row[8]));
            a.setGender(row[9]);
            a.recalculateWaterTarget();
            a.setCanManageExercises(true);
            a.setCanManageUsers(true);
            a.setActive(true);
            list.add(a);
        }
        if (!list.isEmpty()) {
            adminRepository.saveAll(list);
        }
        return adminRepository.findAll();
    }

    private List<ExerciseEntity> seedExercises(List<Admin> admins) {
        if (exerciseRepository.count() >= 20) {
            return exerciseRepository.findAllByOrderByIdAsc();
        }
        Long adminId = admins.isEmpty() ? 1L : admins.get(0).getId();

        String[][] samples = {
                {"chest_pushup", "Standard Push-Up", "Chest", "Bodyweight", "Bodyweight", "assets/gifs/push_up.gif", "https://www.youtube.com/watch?v=IODxDxX7oi4", "Place hands shoulder-width apart, keep body in a rigid plank line, lower chest until elbows reach 90 degrees, and push back up smoothly.", "30", "7.0"},
                {"chest_bench_press", "Barbell Bench Press", "Chest", "Gym", "Barbell", "D:\\New folder (2)\\Workout-App-Mobile\\assets\\gifs\\push_up.gif", "https://www.youtube.com/watch?v=rT7DgCr-3pg", "Lie flat on bench, grip barbell slightly wider than shoulders. Lower bar with control to mid-chest, then drive upwards.", "45", "8.0"},
                {"chest_incline_db", "Incline Dumbbell Press", "Chest", "Gym", "Dumbbell", "assets/gifs/push_up.gif", "https://www.youtube.com/watch?v=8iPEnn-ltC8", "Set bench to 30-45 degree incline. Press dumbbells upward together over upper chest, converging near the peak.", "45", "7.5"},
                {"chest_cable_fly", "Cable Crossover Fly", "Chest", "Gym", "Machine", "assets/gifs/push_up.gif", "https://www.youtube.com/watch?v=taI4XduLpTk", "Stand centered between high pulleys. Bring handles forward and down in a hugging arc, squeezing chest at peak contraction.", "40", "6.2"},
                {"back_superman", "Superman Holds", "Back", "Bodyweight", "Bodyweight", "assets/gifs/superman.gif", "https://www.youtube.com/watch?v=z6PJMT2y8GQ", "Lie face down with arms extended forward. Simultaneously lift chest, arms, and legs off the mat, hold 2 seconds, and lower.", "30", "5.5"},
                {"back_pullup", "Wide Grip Pull-Up", "Back", "Bodyweight", "Bodyweight", "D:\\New folder (2)\\Workout-App-Mobile\\assets\\gifs\\superman.gif", "https://www.youtube.com/watch?v=eGo4IYlbE5g", "Hang from bar with hands wider than shoulders, palms facing away. Pull chest toward the bar, driving elbows down and back.", "40", "8.5"},
                {"back_deadlift", "Conventional Barbell Deadlift", "Back", "Gym", "Barbell", "assets/gifs/superman.gif", "https://www.youtube.com/watch?v=op9kVnSso6Q", "Stand with feet hip-width under the barbell. Hinge at hips with flat spine, grip bar, and drive hips forward to stand tall.", "60", "9.5"},
                {"back_lat_pulldown", "Seated Lat Pulldown", "Back", "Gym", "Machine", "assets/gifs/superman.gif", "https://www.youtube.com/watch?v=CAwf7n6Luuc", "Grip the bar wide, lean back slightly, and pull bar smoothly to upper collarbone while squeezing shoulder blades together.", "45", "6.8"},
                {"legs_squat", "Barbell Back Squat", "Legs", "Gym", "Barbell", "assets/gifs/jumping_jacks.gif", "https://www.youtube.com/watch?v=ultWZbUMPL8", "Rest barbell across upper traps. Sit hips back and down until thighs are parallel to floor, then drive up through heels.", "60", "9.0"},
                {"legs_goblet_squat", "Dumbbell Goblet Squat", "Legs", "Gym", "Dumbbell", "D:\\New folder (2)\\Workout-App-Mobile\\assets\\gifs\\jumping_jacks.gif", "https://www.youtube.com/watch?v=MeIiIdaXTsg", "Hold a single dumbbell vertically at chest height. Keep torso upright as you descend into a deep squat and push back up.", "45", "7.8"},
                {"legs_lunges", "Walking Dumbbell Lunges", "Legs", "Gym", "Dumbbell", "assets/gifs/jumping_jacks.gif", "https://www.youtube.com/watch?v=L8fvypPrzzs", "Step forward with one leg and lower hips until both knees form 90-degree angles. Push through front heel to step forward.", "45", "8.2"},
                {"legs_leg_press", "45-Degree Leg Press", "Legs", "Gym", "Machine", "assets/gifs/jumping_jacks.gif", "https://www.youtube.com/watch?v=IZxyjW7MPJQ", "Place feet shoulder-width on sled. Lower platform until knees reach 90 degrees without rounding lower back, then press up.", "45", "7.5"},
                {"shoulders_ohp", "Standing Overhead Press", "Shoulders", "Gym", "Barbell", "assets/gifs/push_up.gif", "https://www.youtube.com/watch?v=2yjwXTZQDDI", "Brace core and glutes, press barbell from upper chest straight overhead until arms lock out comfortably.", "45", "7.4"},
                {"shoulders_lat_raise", "Dumbbell Lateral Raise", "Shoulders", "Gym", "Dumbbell", "assets/gifs/push_up.gif", "https://www.youtube.com/watch?v=3VcKaXpzqRo", "Hold dumbbells at sides with slight elbow bend. Raise arms out laterally to shoulder height, then lower slowly.", "30", "5.8"},
                {"arms_bicep_curl", "Alternating Dumbbell Curl", "Arms", "Gym", "Dumbbell", "assets/gifs/test.gif", "https://www.youtube.com/watch?v=sAq_ocpRh_I", "Keep elbows pinned at your sides. Curl dumbbells upward with controlled supination and squeeze biceps at the top.", "30", "5.5"},
                {"arms_tricep_pushdown", "Cable Tricep Pushdown", "Arms", "Gym", "Machine", "assets/gifs/test.gif", "https://www.youtube.com/watch?v=2-LAMcpzODU", "Grip cable attachment with elbows tucked at ribs. Extend forearms downward cleanly until arms are fully straight.", "30", "5.4"},
                {"core_mountain_climber", "Mountain Climbers", "Core", "Cardio", "Bodyweight", "assets/gifs/mountain_climber.gif", "https://www.youtube.com/watch?v=nmwgirgXLYM", "Start in high plank. Rapidly alternate driving knees toward chest while keeping hips low and shoulders stacked over wrists.", "30", "10.0"},
                {"core_plank", "Forearm Plank Hold", "Core", "Bodyweight", "Bodyweight", "D:\\New folder (2)\\Workout-App-Mobile\\assets\\gifs\\mountain_climber.gif", "https://www.youtube.com/watch?v=pSHjTRCQxIw", "Rest on forearms and toes, maintaining a straight line from head to heels. Brace abs and breathe steadily.", "45", "4.8"},
                {"full_jumping_jacks", "Jumping Jacks", "Full Body", "Cardio", "Bodyweight", "assets/gifs/jumping_jacks.gif", "https://www.youtube.com/watch?v=c4DAnQ6DtF8", "Jump feet wide while sweeping arms overhead, then return smoothly to starting stance in a steady rhythmic pace.", "45", "9.2"},
                {"full_burpees", "Explosive Burpees", "Full Body", "Cardio", "Bodyweight", "D:\\New folder (2)\\Workout-App-Mobile\\assets\\gifs\\mountain_climber.gif", "https://www.youtube.com/watch?v=TU8QYVW0gDU", "Squat down, kick feet into plank, perform a crisp push-up, jump feet forward, and explode upward into a vertical jump.", "30", "11.5"}
        };

        List<ExerciseEntity> list = new ArrayList<>();
        for (String[] row : samples) {
            if (exerciseRepository.existsByCodeIgnoreCase(row[0])) continue;
            ExerciseEntity ex = new ExerciseEntity();
            ex.setCode(row[0]);
            ex.setName(row[1]);
            ex.setMuscleGroup(row[2]);
            ex.setExerciseType(row[3]);
            ex.setEquipment(row[4]);
            ex.setImageUrl(row[5]);
            ex.setYoutubeUrl(row[6]);
            ex.setInstructions(row[7]);
            ex.setDefaultDurationSec(Integer.parseInt(row[8]));
            ex.setCaloriesPerMin(Double.parseDouble(row[9]));
            ex.setCreatedByAdminId(adminId);
            ex.setCreatedAt(Instant.now());
            ex.setUpdatedAt(Instant.now());
            list.add(ex);
        }
        if (!list.isEmpty()) {
            exerciseRepository.saveAll(list);
        }
        return exerciseRepository.findAllByOrderByIdAsc();
    }

    private List<WeeklySchedule> seedWeeklySchedules(
            List<AppUser> users,
            List<Admin> admins,
            List<ExerciseEntity> exercises
    ) {
        if (scheduleRepository.count() > 0 || users.isEmpty() || exercises.isEmpty()) {
            return scheduleRepository.findAll();
        }

        List<WeeklySchedule> created = new ArrayList<>();
        AppUser primaryUser = users.get(0);
        Admin primaryAdmin = admins.isEmpty() ? null : admins.get(0);

        // 5 routines for member@hydrofit.com
        Object[][] user1Plans = {
                {1, 7, 0, "Chest & Triceps Hypertrophy", "Compound pressing + tricep isolation", new int[]{0, 1, 2, 15}},
                {2, 7, 0, "Back & Biceps Pull Day", "Focus on scapular retraction", new int[]{4, 5, 7, 14}},
                {3, 18, 30, "Core & Cardio Conditioning", "Steady breathing & hydration", new int[]{16, 17, 18}},
                {4, 7, 0, "Leg Day Strength", "Deep squats & lunges", new int[]{8, 9, 10, 11}},
                {6, 9, 0, "Full Body HIIT", "Explosive conditioning circuit", new int[]{18, 19, 16, 0}}
        };
        for (Object[] p : user1Plans) {
            created.add(buildSchedule(primaryUser.getId(), null, p, exercises));
        }

        // 3 routines for admin@hydrofit.com (isolated from user #1)
        if (primaryAdmin != null) {
            Object[][] adminPlans = {
                    {1, 6, 30, "Admin Morning Push", "Bench & overhead press", new int[]{1, 12, 13}},
                    {3, 17, 30, "Admin Pull & Core", "Deadlift & plank holds", new int[]{6, 5, 17}},
                    {5, 17, 30, "Admin Full Body Circuit", "Quick high-energy circuit", new int[]{18, 19, 0}}
            };
            for (Object[] p : adminPlans) {
                created.add(buildSchedule(null, primaryAdmin.getId(), p, exercises));
            }
        }

        // 12 routines across users 2..13 -> total 20 rows in weekly_schedule
        String[] sampleTitles = {
                "Upper Body Tone", "Lower Body Burn", "Morning Cardio", "Strength Foundations",
                "Core Stability", "Push & Pull Split", "Mobility Flow", "Endurance Circuit",
                "Dumbbell Pump", "Glutes & Legs", "HIIT Blast", "Active Recovery"
        };
        for (int i = 0; i < 12; i++) {
            AppUser u = users.get((i + 1) % users.size());
            Object[] p = {
                    (i % 7) + 1,
                    7 + (i % 3) * 4,
                    (i % 2) * 30,
                    sampleTitles[i],
                    "Personalized weekly routine",
                    new int[]{i % exercises.size(), (i + 3) % exercises.size(), (i + 7) % exercises.size()}
            };
            created.add(buildSchedule(u.getId(), null, p, exercises));
        }

        return scheduleRepository.saveAll(created);
    }

    private WeeklySchedule buildSchedule(
            Long userId,
            Long adminId,
            Object[] plan,
            List<ExerciseEntity> exercises
    ) {
        WeeklySchedule s = new WeeklySchedule();
        s.setUserId(userId);
        s.setAdminId(adminId);
        s.setDayOfWeek((Integer) plan[0]);
        s.setTimeHour((Integer) plan[1]);
        s.setTimeMinute((Integer) plan[2]);
        s.setTitle((String) plan[3]);
        s.setDescription((String) plan[4]);

        int[] exIndices = (int[]) plan[5];
        for (int i = 0; i < exIndices.length; i++) {
            ExerciseEntity ex = exercises.get(exIndices[i] % exercises.size());
            WeeklyScheduleExercise link = new WeeklyScheduleExercise();
            link.setWeeklySchedule(s);
            link.setExerciseId(ex.getId());
            link.setExerciseCode(ex.getCode());
            link.setSortOrder(i + 1);
            link.setRestSecondsAfter(i < exIndices.length - 1 ? 60 : 0);
            s.getExercises().add(link);
        }
        return s;
    }

    private void seedWaterHistory(List<AppUser> users, List<Admin> admins) {
        if (waterHistoryRepository.count() > 0 || users.isEmpty()) {
            return;
        }

        AppUser primaryUser = users.get(0);
        Instant now = Instant.now();

        List<WaterHistory> list = new ArrayList<>();
        Object[][] primaryEntries = {
                {350, WaterHistory.CONTEXT_NORMAL, null, "Morning hydration after waking up", 10L},
                {400, WaterHistory.CONTEXT_NORMAL, null, "Pre-lunch hydration", 7L},
                {150, WaterHistory.CONTEXT_WORKOUT_REST, "Standard Push-Up", "Sip during rest between sets (prevent cramps)", 5L},
                {150, WaterHistory.CONTEXT_WORKOUT_REST, "Barbell Bench Press", "Rest interval hydration", 4L},
                {200, WaterHistory.CONTEXT_WORKOUT_REST, "Mountain Climbers", "Post-set cooldown sip", 3L},
                {350, WaterHistory.CONTEXT_NORMAL, null, "Afternoon hydration", 2L},
                {300, WaterHistory.CONTEXT_NORMAL, null, "Post-workout recovery drink", 1L},
                {450, WaterHistory.CONTEXT_NORMAL, null, "Yesterday morning water", 28L},
                {150, WaterHistory.CONTEXT_WORKOUT_REST, "Barbell Back Squat", "Between squat sets", 26L},
                {500, WaterHistory.CONTEXT_NORMAL, null, "Yesterday evening hydration", 22L}
        };

        for (Object[] entry : primaryEntries) {
            WaterHistory w = new WaterHistory();
            w.setUserId(primaryUser.getId());
            w.setAmountMl((Integer) entry[0]);
            w.setDrinkContext((String) entry[1]);
            w.setDailyTargetMl(primaryUser.getDailyWaterTargetMl());
            w.setExerciseName((String) entry[2]);
            w.setNote((String) entry[3]);
            w.setRecordedAt(now.minus((Long) entry[4], ChronoUnit.HOURS));
            list.add(w);
        }

        // 2 entries for primary admin so admin also has hydration history
        if (!admins.isEmpty()) {
            Admin primaryAdmin = admins.get(0);
            for (int k = 0; k < 2; k++) {
                WaterHistory w = new WaterHistory();
                w.setAdminId(primaryAdmin.getId());
                w.setAmountMl(k == 0 ? 350 : 150);
                w.setDrinkContext(k == 0 ? WaterHistory.CONTEXT_NORMAL : WaterHistory.CONTEXT_WORKOUT_REST);
                w.setDailyTargetMl(primaryAdmin.getDailyWaterTargetMl());
                w.setExerciseName(k == 1 ? "Barbell Bench Press" : null);
                w.setNote(k == 0 ? "Admin morning water" : "Admin rest sip");
                w.setRecordedAt(now.minus(k + 2L, ChronoUnit.HOURS));
                list.add(w);
            }
        }

        // 8 more entries across users 2..9 to reach 20 rows total
        for (int i = 1; i <= 8; i++) {
            AppUser u = users.get(i % users.size());
            boolean isRest = i % 2 == 0;
            WaterHistory w = new WaterHistory();
            w.setUserId(u.getId());
            w.setAmountMl(isRest ? (100 + (i % 3) * 50) : (300 + (i % 3) * 100));
            w.setDrinkContext(isRest ? WaterHistory.CONTEXT_WORKOUT_REST : WaterHistory.CONTEXT_NORMAL);
            w.setDailyTargetMl(u.getDailyWaterTargetMl());
            w.setExerciseName(isRest ? "Jumping Jacks" : null);
            w.setNote(isRest ? "Mid-workout rest sip" : "Daily hydration check-in");
            w.setRecordedAt(now.minus(i + 1L, ChronoUnit.HOURS));
            list.add(w);
        }

        waterHistoryRepository.saveAll(list);
    }

    private void seedDailyGoalHistory(
            List<AppUser> users,
            List<Admin> admins,
            List<WeeklySchedule> schedules
    ) {
        if (dailyGoalHistoryRepository.count() > 0 || users.isEmpty()) {
            return;
        }

        AppUser primaryUser = users.get(0);
        LocalDate thisMonday = LocalDate.now().with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
        LocalDate lastMonday = thisMonday.minusWeeks(1);
        LocalDate twoWeeksAgoMonday = thisMonday.minusWeeks(2);

        List<WeeklySchedule> user1Schedules = schedules.stream()
                .filter(s -> primaryUser.getId().equals(s.getUserId()))
                .toList();

        List<DailyGoalHistory> list = new ArrayList<>();

        Object[][] primaryGoals = {
                {thisMonday, 1, "Chest & Triceps Hypertrophy", 50, 4, 4, "HIGH", "COMPLETED", 100, "Hit all compound bench sets", 0},
                {thisMonday, 2, "Back & Biceps Pull Day", 55, 4, 4, "HIGH", "COMPLETED", 100, "Smooth lat pulldown progression", 1},
                {thisMonday, 3, "Core & Cardio Conditioning", 30, 3, 2, "MEDIUM", "PARTIAL", 67, "Completed 2 of 3 exercises", 2},
                {thisMonday, 4, "Leg Day Strength", 60, 4, 4, "HIGH", "COMPLETED", 100, "Squats and lunges felt strong", 3},
                {thisMonday, 6, "Full Body HIIT", 45, 4, 2, "HIGH", "PARTIAL", 50, "In progress today", 4},
                {lastMonday, 1, "Chest & Triceps Hypertrophy", 50, 4, 4, "HIGH", "COMPLETED", 100, "Week 2 opener completed", 0},
                {lastMonday, 2, "Back & Biceps Pull Day", 55, 4, 4, "HIGH", "COMPLETED", 100, "Pull progression solid", 1},
                {lastMonday, 3, "Core & Cardio Conditioning", 30, 3, 0, "MEDIUM", "MISSED", 0, "Missed due to overtime", 2},
                {lastMonday, 4, "Leg Day Strength", 60, 4, 4, "HIGH", "COMPLETED", 100, "Full squat volume completed", 3},
                {lastMonday, 6, "Full Body HIIT", 45, 4, 3, "HIGH", "PARTIAL", 75, "3 of 4 exercises done", 4},
                {twoWeeksAgoMonday, 1, "Chest & Triceps Hypertrophy", 45, 4, 4, "MEDIUM", "COMPLETED", 100, "Baseline week 1", 0},
                {twoWeeksAgoMonday, 4, "Leg Day Strength", 50, 4, 4, "HIGH", "COMPLETED", 100, "Strong recovery", 3}
        };

        for (Object[] row : primaryGoals) {
            LocalDate weekStart = (LocalDate) row[0];
            int dayOfWeek = (Integer) row[1];
            int schedIdx = (Integer) row[10];
            DailyGoalHistory g = new DailyGoalHistory();
            g.setUserId(primaryUser.getId());
            if (schedIdx < user1Schedules.size()) {
                g.setWeeklyScheduleId(user1Schedules.get(schedIdx).getId());
            }
            g.setWeekStartDate(weekStart);
            g.setDayOfWeek(dayOfWeek);
            g.setGoalDate(weekStart.plusDays(dayOfWeek - 1L));
            g.setGoalTitle((String) row[2]);
            g.setTargetDurationMin((Integer) row[3]);
            g.setTargetExercises((Integer) row[4]);
            g.setCompletedExercises((Integer) row[5]);
            g.setIntensityLevel((String) row[6]);
            g.setStatus((String) row[7]);
            g.setAdherencePercent((Integer) row[8]);
            g.setNotes((String) row[9]);
            list.add(g);
        }

        // 3 goals for primary admin linked to admin's schedules
        if (!admins.isEmpty()) {
            Admin primaryAdmin = admins.get(0);
            List<WeeklySchedule> adminSchedules = schedules.stream()
                    .filter(s -> primaryAdmin.getId().equals(s.getAdminId()))
                    .toList();
            for (int i = 0; i < Math.min(3, adminSchedules.size()); i++) {
                WeeklySchedule s = adminSchedules.get(i);
                DailyGoalHistory g = new DailyGoalHistory();
                g.setAdminId(primaryAdmin.getId());
                g.setWeeklyScheduleId(s.getId());
                g.setWeekStartDate(thisMonday);
                g.setDayOfWeek(s.getDayOfWeek());
                g.setGoalDate(thisMonday.plusDays(s.getDayOfWeek() - 1L));
                g.setGoalTitle(s.getTitle());
                g.setTargetDurationMin(35);
                g.setTargetExercises(Math.max(1, s.getExercises().size()));
                g.setCompletedExercises(i == 0 ? g.getTargetExercises() : 1);
                g.setIntensityLevel(i == 2 ? "HIGH" : "MEDIUM");
                g.setStatus(i == 0 ? "COMPLETED" : "PARTIAL");
                g.setAdherencePercent(i == 0 ? 100 : 50);
                g.setNotes("Admin personal workout log");
                list.add(g);
            }
        }

        // 5 more rows across users 2..6 to reach 20 rows total
        for (int i = 0; i < 5; i++) {
            AppUser u = users.get((i + 1) % users.size());
            int day = (i % 5) + 1;
            DailyGoalHistory g = new DailyGoalHistory();
            g.setUserId(u.getId());
            g.setWeekStartDate(thisMonday);
            g.setDayOfWeek(day);
            g.setGoalDate(thisMonday.plusDays(day - 1L));
            g.setGoalTitle("Member Weekly Session #" + (i + 1));
            g.setTargetDurationMin(40 + i * 5);
            g.setTargetExercises(4);
            g.setCompletedExercises(i % 2 == 0 ? 4 : 2);
            g.setIntensityLevel(i % 2 == 0 ? "HIGH" : "MEDIUM");
            g.setStatus(i % 2 == 0 ? "COMPLETED" : "PARTIAL");
            g.setAdherencePercent(i % 2 == 0 ? 100 : 50);
            g.setNotes("Weekly adherence check-in");
            list.add(g);
        }

        dailyGoalHistoryRepository.saveAll(list);
    }
}
