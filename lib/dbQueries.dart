import 'package:sqflite/sqflite.dart';
import 'dbHelper.dart';

class StaffQueries {
  final dbHelper = DatabaseHelper();

  // ---------- CREATE TABLES ----------
  Future<void> createTables() async {
    final db = await dbHelper.database;

    await db.execute('''
      CREATE TABLE IF NOT EXISTS managers(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS departments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        manager_id INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS staff(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        department_id INTEGER NOT NULL,
        first_name TEXT NOT NULL,
        last_name TEXT NOT NULL,
        job_title TEXT,
        email TEXT NOT NULL UNIQUE,
        phone TEXT,
        gender TEXT,
        date_of_birth TEXT,
        work_class TEXT,
        work_start TEXT,
        work_end TEXT,
        work_days TEXT,
        password TEXT,
        manager_id INTEGER,
        day_off_allowance INTEGER DEFAULT 20,
        FOREIGN KEY(department_id) REFERENCES departments(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tasks(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT,
        priority TEXT,
        deadline TEXT,
        status TEXT DEFAULT 'Pending',
        progress INTEGER DEFAULT 0,
        decline_reason TEXT,
        manager_id INTEGER,
        FOREIGN KEY(employee_id) REFERENCES staff(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS day_off_requests(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_id INTEGER NOT NULL,
        day_off_date TEXT NOT NULL,
        day_off_end TEXT,
        reason TEXT NOT NULL,
        message TEXT,
        status TEXT DEFAULT 'Pending',
        manager_reply TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        manager_id INTEGER,
        FOREIGN KEY(employee_id) REFERENCES staff(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS task_comments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        task_id INTEGER NOT NULL,
        author TEXT NOT NULL,
        comment_text TEXT NOT NULL,
        created_at TEXT,
        FOREIGN KEY(task_id) REFERENCES tasks(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS daily_reports(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_id INTEGER NOT NULL,
        report_date TEXT NOT NULL,
        report_text TEXT NOT NULL,
        status TEXT DEFAULT 'New',
        created_at TEXT,
        manager_id INTEGER,
        FOREIGN KEY(employee_id) REFERENCES staff(id)
      )
    ''');

    // Old databases: add the new columns (an error just means the column already exists)
    final newColumns = [
      'ALTER TABLE staff ADD COLUMN work_days TEXT',
      'ALTER TABLE staff ADD COLUMN password TEXT',
      'ALTER TABLE tasks ADD COLUMN decline_reason TEXT',
      'ALTER TABLE day_off_requests ADD COLUMN day_off_end TEXT',
      'ALTER TABLE departments ADD COLUMN manager_id INTEGER',
      'ALTER TABLE staff ADD COLUMN manager_id INTEGER',
      'ALTER TABLE tasks ADD COLUMN manager_id INTEGER',
      'ALTER TABLE day_off_requests ADD COLUMN manager_id INTEGER',
      'ALTER TABLE daily_reports ADD COLUMN manager_id INTEGER',
      'ALTER TABLE staff ADD COLUMN day_off_allowance INTEGER DEFAULT 20',
    ];
    for (final sql in newColumns) {
      try {
        await db.execute(sql);
      } catch (e) {}
    }
  }

  // ---------- DEPARTMENTS ----------
  Future<int> insertDepartment(String name, int managerId) async {
    final db = await dbHelper.database;
    return await db.insert('departments', {'name': name, 'manager_id': managerId});
  }

  Future<List<Map<String, dynamic>>> selectDepartments(int managerId) async {
    final db = await dbHelper.database;
    return await db.query(
      'departments',
      where: 'manager_id = ?',
      whereArgs: [managerId],
      orderBy: 'id DESC',
    );
  }

  Future<List<Map<String, dynamic>>> selectDepartmentById(int id) async {
    final db = await dbHelper.database;
    return await db.query('departments', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> countStaffInDepartment(int departmentId) async {
    final db = await dbHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM staff WHERE department_id = ?',
      [departmentId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ---------- STAFF ----------
  Future<int> insertStaff(Map<String, dynamic> staff) async {
    final db = await dbHelper.database;
    return await db.insert('staff', staff);
  }

  Future<List<Map<String, dynamic>>> selectStaffByDepartment(int departmentId) async {
    final db = await dbHelper.database;
    return await db.query(
      'staff',
      where: 'department_id = ?',
      whereArgs: [departmentId],
      orderBy: 'id DESC',
    );
  }

  Future<List<Map<String, dynamic>>> selectStaffById(int id) async {
    final db = await dbHelper.database;
    return await db.query('staff', where: 'id = ?', whereArgs: [id]);
  }

  // ADDED: Get all staff for the dropdown in tasks screen
  Future<List<Map<String, dynamic>>> selectAllStaff(int managerId) async {
    final db = await dbHelper.database;
    return await db.query('staff', where: 'manager_id = ?', whereArgs: [managerId]);
  }

  // NEW: employee login
  Future<List<Map<String, dynamic>>> selectStaffByEmail(String email) async {
    final db = await dbHelper.database;
    return await db.query('staff', where: 'email = ?', whereArgs: [email]);
  }

  // ---------- TASKS ----------
  Future<int> insertTask(Map<String, dynamic> task) async {
    final db = await dbHelper.database;
    return await db.insert('tasks', task);
  }

  Future<List<Map<String, dynamic>>> selectTasksByEmployee(int employeeId) async {
    final db = await dbHelper.database;
    return await db.query(
      'tasks',
      where: 'employee_id = ?',
      whereArgs: [employeeId],
    );
  }

  // ADDED: Get all tasks for the tasks screen
  Future<List<Map<String, dynamic>>> selectAllTasks(int managerId) async {
    final db = await dbHelper.database;
    return await db.query(
      'tasks',
      where: 'manager_id = ?',
      whereArgs: [managerId],
      orderBy: 'id DESC',
    );
  }

  // NEW: Update task status (employee marks a task as Completed)
  Future<int> updateTaskStatus(int taskId, String status, int progress) async {
    final db = await dbHelper.database;
    return await db.update(
      'tasks',
      {'status': status, 'progress': progress},
      where: 'id = ?',
      whereArgs: [taskId],
    );
  }

  // ---------- DAY OFF REQUESTS ----------
  Future<int> insertDayOffRequest(Map<String, dynamic> request) async {
    final db = await dbHelper.database;
    return await db.insert('day_off_requests', request);
  }

  Future<List<Map<String, dynamic>>> selectDayOffRequests(int managerId) async {
    final db = await dbHelper.database;
    return await db.query(
      'day_off_requests',
      where: 'manager_id = ?',
      whereArgs: [managerId],
      orderBy: 'id DESC',
    );
  }

  // ADDED: Update request status (Approve/Decline)
  Future<int> updateRequestStatus(int requestId, String status, String reply) async {
    final db = await dbHelper.database;
    return await db.update(
      'day_off_requests',
      {'status': status, 'manager_reply': reply},
      where: 'id = ?',
      whereArgs: [requestId],
    );
  }

  // NEW: edit and delete
  Future<int> updateStaff(int id, Map<String, dynamic> staff) async {
    final db = await dbHelper.database;
    return await db.update('staff', staff, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteStaff(int id) async {
    final db = await dbHelper.database;
    final myTasks = await db.query('tasks', where: 'employee_id = ?', whereArgs: [id]);
    for (final t in myTasks) {
      await db.delete('task_comments', where: 'task_id = ?', whereArgs: [t['id']]);
    }
    await db.delete('daily_reports', where: 'employee_id = ?', whereArgs: [id]);
    await db.delete('tasks', where: 'employee_id = ?', whereArgs: [id]);
    await db.delete('day_off_requests', where: 'employee_id = ?', whereArgs: [id]);
    await db.delete('staff', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteDepartment(int id) async {
    final db = await dbHelper.database;
    return await db.delete('departments', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteTask(int id) async {
    final db = await dbHelper.database;
    await db.delete('task_comments', where: 'task_id = ?', whereArgs: [id]);
    return await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  // NEW: manager gives an unfinished task to another employee
  Future<int> reassignTask(int taskId, int newEmployeeId, String description) async {
    final db = await dbHelper.database;
    return await db.update(
      'tasks',
      {
        'employee_id': newEmployeeId,
        'status': 'Pending',
        'progress': 0,
        'decline_reason': '',
        'description': description,
      },
      where: 'id = ?',
      whereArgs: [taskId],
    );
  }

  // NEW: employee declines or cannot finish a task, with a reason
  Future<int> updateTaskWithReason(int taskId, String status, int progress, String reason) async {
    final db = await dbHelper.database;
    return await db.update(
      'tasks',
      {'status': status, 'progress': progress, 'decline_reason': reason},
      where: 'id = ?',
      whereArgs: [taskId],
    );
  }

  // NEW: day-off requests of one employee
  Future<List<Map<String, dynamic>>> selectRequestsByEmployee(int employeeId) async {
    final db = await dbHelper.database;
    return await db.query(
      'day_off_requests',
      where: 'employee_id = ?',
      whereArgs: [employeeId],
      orderBy: 'id DESC',
    );
  }

  // NEW: one task, and task comments
  Future<List<Map<String, dynamic>>> selectTaskById(int id) async {
    final db = await dbHelper.database;
    return await db.query('tasks', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> insertComment(Map<String, dynamic> comment) async {
    final db = await dbHelper.database;
    return await db.insert('task_comments', comment);
  }

  Future<List<Map<String, dynamic>>> selectCommentsByTask(int taskId) async {
    final db = await dbHelper.database;
    return await db.query(
      'task_comments',
      where: 'task_id = ?',
      whereArgs: [taskId],
      orderBy: 'id ASC',
    );
  }

  // NEW: daily reports
  Future<int> insertReport(Map<String, dynamic> report) async {
    final db = await dbHelper.database;
    return await db.insert('daily_reports', report);
  }

  Future<List<Map<String, dynamic>>> selectReportByDate(int employeeId, String date) async {
    final db = await dbHelper.database;
    return await db.query(
      'daily_reports',
      where: 'employee_id = ? AND report_date = ?',
      whereArgs: [employeeId, date],
    );
  }

  Future<int> updateReport(int id, String text, String createdAt) async {
    final db = await dbHelper.database;
    return await db.update(
      'daily_reports',
      {'report_text': text, 'status': 'New', 'created_at': createdAt},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> selectAllReports(int managerId) async {
    final db = await dbHelper.database;
    return await db.query(
      'daily_reports',
      where: 'manager_id = ?',
      whereArgs: [managerId],
      orderBy: 'id DESC',
    );
  }

  Future<int> markReportSeen(int id) async {
    final db = await dbHelper.database;
    return await db.update(
      'daily_reports',
      {'status': 'Seen'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // NEW: manager accounts
  Future<int> insertManager(Map<String, dynamic> manager) async {
    final db = await dbHelper.database;
    return await db.insert('managers', manager);
  }

  Future<List<Map<String, dynamic>>> selectManagerByEmail(String email) async {
    final db = await dbHelper.database;
    return await db.query('managers', where: 'email = ?', whereArgs: [email]);
  }

  // NEW: edit or cancel a request (only while it is still Pending)
  Future<int> updateDayOffRequest(int id, Map<String, dynamic> data) async {
    final db = await dbHelper.database;
    return await db.update(
      'day_off_requests',
      data,
      where: 'id = ? AND status = ?',
      whereArgs: [id, 'Pending'],
    );
  }

  Future<int> deleteDayOffRequest(int id) async {
    final db = await dbHelper.database;
    return await db.delete(
      'day_off_requests',
      where: 'id = ? AND status = ?',
      whereArgs: [id, 'Pending'],
    );
  }

  // NEW: passwords and account recovery
  Future<List<Map<String, dynamic>>> selectManagerById(int id) async {
    final db = await dbHelper.database;
    return await db.query('managers', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> updateManagerPassword(int id, String password) async {
    final db = await dbHelper.database;
    return await db.update('managers', {'password': password}, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> updateStaffPassword(int id, String password) async {
    final db = await dbHelper.database;
    return await db.update('staff', {'password': password}, where: 'id = ?', whereArgs: [id]);
  }
}
