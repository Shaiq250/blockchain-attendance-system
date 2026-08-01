// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol"; // For potential future signature verification if needed
import "@openzeppelin/contracts/access/Ownable.sol"; // Using OpenZeppelin's Ownable for admin management

contract AttendanceSystem is Ownable {
    using ECDSA for bytes32;

    // --- Structs ---
    struct Teacher {
        bytes32 id; // Use bytes32 for flexibility, can be hash of username/ID
        string name;
        bytes32 passwordHash; // Store hash of password, NOT plain text (verify off-chain)
        bytes32[] assignedCourses;
        address walletAddress; // Associated Ethereum address for authorization
        bool exists;
    }

    struct Student {
        bytes32 id;
        string name;
        bytes32 passwordHash; // Store hash of password, NOT plain text (verify off-chain)
        bytes32[] enrolledCourses;
        address walletAddress; // Associated Ethereum address for authorization
        bool exists;
    }

    struct Course {
        bytes32 id;
        string name;
        bytes32 assignedTeacherId; // ID of the teacher assigned
        bool exists;
    }

    struct AttendanceRecord {
        uint date;      // YYYYMMDD format as uint
        bool isPresent;
    }

    // --- State Variables ---
    mapping(bytes32 => Teacher) public teachers; // teacherId => Teacher data
    mapping(address => bytes32) public teacherAddressToId; // teacher wallet address => teacherId
    mapping(bytes32 => Student) public students; // studentId => Student data
    mapping(address => bytes32) public studentAddressToId; // student wallet address => studentId
    mapping(bytes32 => Course) public courses;   // courseId => Course data
    mapping(bytes32 => mapping(bytes32 => uint)) public presentAttendanceDays; // studentId => courseId => count

    // Track enrollments and assignments
    mapping(bytes32 => mapping(bytes32 => bool)) public isEnrolled; // studentId => courseId => bool
    mapping(bytes32 => mapping(bytes32 => bool)) public isAssigned; // teacherId => courseId => bool
    mapping(bytes32 => bytes32[]) public studentsInCourse; // courseId => array of studentIds // <<< NEW MAPPING
    mapping(bytes32 => mapping(bytes32 => AttendanceRecord[])) public studentCourseAttendance;

    // Attendance Data: studentId => courseId => date (YYYYMMDD uint) => isPresent (bool)
    mapping(bytes32 => mapping(bytes32 => mapping(uint => bool))) public attendanceRecords;
    // To prevent marking attendance multiple times for the same student/course/date
    mapping(bytes32 => mapping(bytes32 => mapping(uint => bool))) public attendanceMarked;
    // Keep track of total days attendance was marked for percentage calculation
    mapping(bytes32 => mapping(bytes32 => uint)) public totalAttendanceDays; // studentId => courseId => count

    // --- Events ---
    // Inherits OwnershipTransferred from Ownable
    event TeacherAdded(bytes32 indexed teacherId, string name, address indexed walletAddress);
    event StudentAdded(bytes32 indexed studentId, string name, address indexed walletAddress);
    event CourseAdded(bytes32 indexed courseId, string name);
    event TeacherAssignedToCourse(bytes32 indexed teacherId, bytes32 indexed courseId);
    event StudentEnrolled(bytes32 indexed studentId, bytes32 indexed courseId);
    event AttendanceMarked(bytes32 indexed teacherId, bytes32 indexed studentId, bytes32 indexed courseId, uint date, bool isPresent);

    // --- Constructor ---
    // Ownable constructor sets the initial owner to msg.sender
    constructor() Ownable(msg.sender) {}

    // --- Modifiers ---
    // onlyOwner is inherited from Ownable

    modifier onlyExistingTeacher(bytes32 _teacherId) {
        require(teachers[_teacherId].exists, "Teacher does not exist");
        _;
    }

    modifier onlyExistingStudent(bytes32 _studentId) {
        require(students[_studentId].exists, "Student does not exist");
        _;
    }

    modifier onlyExistingCourse(bytes32 _courseId) {
        require(courses[_courseId].exists, "Course does not exist");
        _;
    }

    // Modifier to check if the caller is the specific teacher associated with the ID
    modifier onlyTeacher(bytes32 _teacherId) {
        require(teachers[_teacherId].exists, "Teacher does not exist");
        require(teachers[_teacherId].walletAddress == msg.sender, "Caller is not the authorized teacher for this ID");
        _;
    }

     // Modifier to check if the caller is the specific student associated with the ID
    modifier onlyStudent(bytes32 _studentId) {
        require(students[_studentId].exists, "Student does not exist");
        require(students[_studentId].walletAddress == msg.sender, "Caller is not the authorized student for this ID");
        _;
    }

    // Modifier to check if the caller is the teacher assigned to the specific course
    modifier onlyAssignedTeacherForCourse(bytes32 _courseId) {
        require(courses[_courseId].exists, "Course does not exist");
        bytes32 teacherId = courses[_courseId].assignedTeacherId;
        require(teacherId != bytes32(0), "No teacher assigned to this course");
        require(teachers[teacherId].exists, "Assigned teacher does not exist");
        require(teachers[teacherId].walletAddress == msg.sender, "Caller is not the teacher assigned to this course");
        _;
    }


    // --- Admin Functions ---

    /**
     * @notice Adds a new teacher. Only callable by the owner.
     * @param _id Unique identifier for the teacher (e.g., hash of username).
     * @param _name Name of the teacher.
     * @param _passwordHash Hash of the teacher's password (verify off-chain).
     * @param _walletAddress The teacher's Ethereum wallet address for on-chain actions.
     */
    function addTeacher(bytes32 _id, string memory _name, bytes32 _passwordHash, address _walletAddress) external onlyOwner {
        // Check 1: Ensure this specific teacher ID (hash of name) doesn't already exist.
        require(!teachers[_id].exists, "Teacher ID already exists");
        // Check 2: Ensure the provided wallet address is valid (not the zero address).
        require(_walletAddress != address(0), "Invalid wallet address");
        // Check 3: Ensure this wallet address isn't already linked to a *different* teacher ID.
        require(teacherAddressToId[_walletAddress] == bytes32(0), "Wallet address already associated with another teacher");

        teachers[_id] = Teacher({
            id: _id,
            name: _name,
            passwordHash: _passwordHash,
            assignedCourses: new bytes32[](0),
            walletAddress: _walletAddress,
            exists: true
        });
        teacherAddressToId[_walletAddress] = _id;
        emit TeacherAdded(_id, _name, _walletAddress);
    }

    /**
     * @notice Adds a new course. Only callable by the owner.
     * @param _id Unique identifier for the course.
     * @param _name Name of the course.
     */
    function addCourse(bytes32 _id, string memory _name) external onlyOwner {
        require(!courses[_id].exists, "Course ID already exists");
        require(bytes(_name).length > 0, "Course name cannot be empty");

        courses[_id] = Course({
            id: _id,
            name: _name,
            assignedTeacherId: bytes32(0), // Initially unassigned
            exists: true
        });
        emit CourseAdded(_id, _name);
    }

    /**
     * @notice Assigns an existing teacher to an existing course. Only callable by the owner.
     * @param _teacherId The ID of the teacher to assign.
     * @param _courseId The ID of the course to assign the teacher to.
     */
    function assignTeacherToCourse(bytes32 _teacherId, bytes32 _courseId)
        external
        onlyOwner
        onlyExistingTeacher(_teacherId)
        onlyExistingCourse(_courseId)
    {
        require(courses[_courseId].assignedTeacherId == bytes32(0), "Course already has a teacher assigned");
        // Optional: Check if teacher is already assigned to this course (redundant with above check but good practice)
        require(!isAssigned[_teacherId][_courseId], "Teacher already marked as assigned (consistency check)");

        courses[_courseId].assignedTeacherId = _teacherId;
        teachers[_teacherId].assignedCourses.push(_courseId);
        isAssigned[_teacherId][_courseId] = true;

        emit TeacherAssignedToCourse(_teacherId, _courseId);
    }

     /**
     * @notice Adds a new student. Only callable by the owner.
     * @param _id Unique identifier for the student (e.g., hash of username).
     * @param _name Name of the student.
     * @param _passwordHash Hash of the student's password (verify off-chain).
     * @param _walletAddress The student's Ethereum wallet address for on-chain actions.
     */
    function addStudent(bytes32 _id, string memory _name, bytes32 _passwordHash, address _walletAddress) external onlyOwner {
        require(!students[_id].exists, "Student ID already exists");
        require(_walletAddress != address(0), "Invalid wallet address");
        require(studentAddressToId[_walletAddress] == bytes32(0), "Wallet address already associated with another student");


        students[_id] = Student({
            id: _id,
            name: _name,
            passwordHash: _passwordHash,
            enrolledCourses: new bytes32[](0),
            walletAddress: _walletAddress,
            exists: true
        });
        studentAddressToId[_walletAddress] = _id;
        emit StudentAdded(_id, _name, _walletAddress);
    }

    /**
     * @notice Enrolls an existing student in an existing course. Only callable by the owner.
     * @param _studentId The ID of the student to enroll.
     * @param _courseId The ID of the course to enroll the student in.
     */
    function enrollStudent(bytes32 _studentId, bytes32 _courseId)
        external
        onlyOwner
        onlyExistingStudent(_studentId)
        onlyExistingCourse(_courseId)
    {
        require(!isEnrolled[_studentId][_courseId], "Student already enrolled in this course");

        students[_studentId].enrolledCourses.push(_courseId);
        isEnrolled[_studentId][_courseId] = true;
        studentsInCourse[_courseId].push(_studentId); // <<< MODIFIED LINE: Add student to the course list

        emit StudentEnrolled(_studentId, _courseId);
    }

    // --- Teacher Functions ---

    /**
     * @notice Marks attendance for a student in a specific course on a given date.
     * @dev Callable only by the teacher assigned to the course.
     * @param _studentId The ID of the student.
     * @param _courseId The ID of the course.
     * @param _date The date of the attendance (e.g., YYYYMMDD format as uint).
     * @param _isPresent Boolean indicating if the student was present.
     */
    /**
     * @notice Marks attendance for a student in a specific course on a given date.
     * @dev Callable only by the teacher assigned to the course.
     * @param _studentId The ID of the student.
     * @param _courseId The ID of the course.
     * @param _date The date of the attendance (e.g., YYYYMMDD format as uint).
     * @param _isPresent Boolean indicating if the student was present.
     */
    function markAttendance(bytes32 _studentId, bytes32 _courseId, uint _date, bool _isPresent)
        external
        onlyAssignedTeacherForCourse(_courseId) // Ensures caller is the assigned teacher
        onlyExistingStudent(_studentId)
    {
        require(isEnrolled[_studentId][_courseId], "Student is not enrolled in this course");
        require(!attendanceMarked[_studentId][_courseId][_date], "Attendance already marked for this student, course, and date");

        attendanceRecords[_studentId][_courseId][_date] = _isPresent;
        attendanceMarked[_studentId][_courseId][_date] = true;

        // Update counts for percentage calculation
        totalAttendanceDays[_studentId][_courseId]++;
        if (_isPresent) {
            presentAttendanceDays[_studentId][_courseId]++;
        }

        // <<< NEW LINE: Add record to the array >>>
        studentCourseAttendance[_studentId][_courseId].push(AttendanceRecord({date: _date, isPresent: _isPresent}));

        // Get teacher ID from course to emit event
        bytes32 teacherId = courses[_courseId].assignedTeacherId;
        emit AttendanceMarked(teacherId, _studentId, _courseId, _date, _isPresent);
    }

    // --- Student Functions ---
    // Primarily view functions, actions are performed by admin/teacher

    // --- View Functions ---

    /**
     * @notice Gets the details of a specific teacher.
     * @param _teacherId The ID of the teacher.
     * @return Teacher struct containing teacher details.
     */
    function getTeacherDetails(bytes32 _teacherId) external view onlyExistingTeacher(_teacherId) returns (Teacher memory) {
        return teachers[_teacherId];
    }

     /**
     * @notice Gets the details of a specific student.
     * @param _studentId The ID of the student.
     * @return Student struct containing student details.
     */
    function getStudentDetails(bytes32 _studentId) external view onlyExistingStudent(_studentId) returns (Student memory) {
        return students[_studentId];
    }

    /**
     * @notice Gets the details of a specific course.
     * @param _courseId The ID of the course.
     * @return Course struct containing course details.
     */
    function getCourseDetails(bytes32 _courseId) external view onlyExistingCourse(_courseId) returns (Course memory) {
        return courses[_courseId];
    }

    /**
     * @notice Gets the list of course IDs assigned to the calling teacher.
     * @return An array of course IDs.
     */
    function getMyAssignedCourses() external view returns (bytes32[] memory) {
        bytes32 teacherId = teacherAddressToId[msg.sender];
        require(teacherId != bytes32(0), "Caller is not a registered teacher");
        require(teachers[teacherId].exists, "Teacher record not found for caller");
        return teachers[teacherId].assignedCourses;
    }

     /**
     * @notice Gets the list of course IDs the calling student is enrolled in.
     * @return An array of course IDs.
     */
    function getMyEnrolledCourses() external view returns (bytes32[] memory) {
        bytes32 studentId = studentAddressToId[msg.sender];
        require(studentId != bytes32(0), "Caller is not a registered student");
         require(students[studentId].exists, "Student record not found for caller");
        return students[studentId].enrolledCourses;
    }

    /**
     * @notice Gets the attendance status for the calling student for a specific course and date.
     * @param _courseId The ID of the course.
     * @param _date The date (YYYYMMDD).
     * @return isPresent True if present, false otherwise.
     * @return marked True if attendance was marked for this date, false otherwise.
     */
    function getMyAttendanceStatus(bytes32 _courseId, uint _date) external view returns (bool isPresent, bool marked) {
        bytes32 studentId = studentAddressToId[msg.sender];
         require(studentId != bytes32(0), "Caller is not a registered student");
         require(students[studentId].exists, "Student record not found for caller");
         require(isEnrolled[studentId][_courseId], "Student not enrolled in this course");

        marked = attendanceMarked[studentId][_courseId][_date];
        if (marked) {
            isPresent = attendanceRecords[studentId][_courseId][_date];
        } else {
            isPresent = false; // Default to false if not marked
        }
        return (isPresent, marked);
    }

     /**
     * @notice Gets the attendance status for a specific student (viewable by assigned teacher).
     * @param _studentId The ID of the student.
     * @param _courseId The ID of the course.
     * @param _date The date (YYYYMMDD).
     * @return isPresent True if present, false otherwise.
     * @return marked True if attendance was marked for this date, false otherwise.
     */
    function getStudentAttendanceStatus(bytes32 _studentId, bytes32 _courseId, uint _date)
        external
        view
        onlyAssignedTeacherForCourse(_courseId) // Check if caller is the teacher for the course
        onlyExistingStudent(_studentId)
        returns (bool isPresent, bool marked)
    {
         require(isEnrolled[_studentId][_courseId], "Student not enrolled in this course");

        marked = attendanceMarked[_studentId][_courseId][_date];
        if (marked) {
            isPresent = attendanceRecords[_studentId][_courseId][_date];
        } else {
            isPresent = false; // Default to false if not marked
        }
        return (isPresent, marked);
    }


    /**
     * @notice Calculates the attendance percentage for the calling student in a specific course.
     * @param _courseId The ID of the course.
     * @return percentage The attendance percentage (0-100). Returns 0 if no attendance marked.
     */
    function getMyAttendancePercentage(bytes32 _courseId) external view returns (uint percentage) {
        bytes32 studentId = studentAddressToId[msg.sender];
        require(studentId != bytes32(0), "Caller is not a registered student");
        require(students[studentId].exists, "Student record not found for caller");
        require(isEnrolled[studentId][_courseId], "Student not enrolled in this course");

        uint totalDays = totalAttendanceDays[studentId][_courseId];
        uint presentDays = presentAttendanceDays[studentId][_courseId];

        if (totalDays == 0) {
            return 0; // Avoid division by zero
        }

        // Calculate percentage (multiply by 100 before dividing for precision)
        percentage = (presentDays * 100) / totalDays;
        return percentage;
    }

         /**
     * @notice Calculates the attendance percentage for a specific student in a specific course (viewable by assigned teacher).
     * @param _studentId The ID of the student.
     * @param _courseId The ID of the course.
     * @return percentage The attendance percentage (0-100). Returns 0 if no attendance marked.
     */
    function getStudentAttendancePercentage(bytes32 _studentId, bytes32 _courseId)
        external
        view
        onlyAssignedTeacherForCourse(_courseId) // Check if caller is the teacher for the course
        onlyExistingStudent(_studentId)
        returns (uint percentage)
    {
        require(isEnrolled[_studentId][_courseId], "Student not enrolled in this course");

        // --- CORRECTION HERE ---
        // Use the parameter _studentId (with underscore)
        uint totalDays = totalAttendanceDays[_studentId][_courseId];
        uint presentDays = presentAttendanceDays[_studentId][_courseId];
        // --- END CORRECTION ---

        if (totalDays == 0) {
            return 0; // Avoid division by zero
        }

        // Calculate percentage (multiply by 100 before dividing for precision)
        percentage = (presentDays * 100) / totalDays;
        return percentage;
    }

    /** <<< NEW FUNCTION >>>
     * @notice Gets the list of student IDs enrolled in a specific course.
     * @param _courseId The ID of the course.
     * @return An array of student IDs.
     */
    function getEnrolledStudentsForCourse(bytes32 _courseId) external view onlyExistingCourse(_courseId) returns (bytes32[] memory) {
        return studentsInCourse[_courseId];
    }

    /** <<< NEW FUNCTION >>>
     * @notice Gets all attendance records for the calling student in a specific course.
     * @param _courseId The ID of the course.
     * @return An array of AttendanceRecord structs.
     */
    function getAllMyAttendanceForCourse(bytes32 _courseId)
        external
        view
        returns (AttendanceRecord[] memory)
    {
        bytes32 studentId = studentAddressToId[msg.sender];
        require(studentId != bytes32(0), "Caller is not a registered student");
        require(students[studentId].exists, "Student record not found for caller");
        require(isEnrolled[studentId][_courseId], "Student not enrolled in this course");

        return studentCourseAttendance[studentId][_courseId];
    }

    // --- Helper Functions ---

    /**
     * @notice Helper to generate a bytes32 hash from a string (e.g., for IDs).
     * @dev Use this off-chain ideally, but provided here for convenience/example.
     * @param _input The string to hash.
     * @return The keccak256 hash as bytes32.
     */
    function generateId(string memory _input) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(_input));
    }

}