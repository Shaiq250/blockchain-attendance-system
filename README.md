# 🎓 Blockchain Attendance System

<div align="center">

![Solidity](https://img.shields.io/badge/Solidity-0.8.28-363636?style=for-the-badge&logo=solidity)
![Hardhat](https://img.shields.io/badge/Hardhat-2.23.0-yellow?style=for-the-badge)
![OpenZeppelin](https://img.shields.io/badge/OpenZeppelin-5.3.0-4E5EE4?style=for-the-badge&logo=openzeppelin)
![Ethers.js](https://img.shields.io/badge/Ethers.js-6.7.0-2535a0?style=for-the-badge)
![MetaMask](https://img.shields.io/badge/MetaMask-Required-E2761B?style=for-the-badge&logo=metamask)
![License](https://img.shields.io/badge/License-MIT-green?style=for-the-badge)

**A decentralized attendance management system powered by Ethereum smart contracts.**  
All attendance records are stored immutably on the blockchain — tamper-proof, transparent, and fully auditable.

</div>

---

## 📑 Table of Contents

- [Overview](#-overview)
- [Features](#-features)
- [Tech Stack](#-tech-stack)
- [Project Structure](#-project-structure)
- [Smart Contract Architecture](#-smart-contract-architecture)
- [Frontend Pages](#-frontend-pages)
- [Prerequisites](#-prerequisites)
- [Installation](#-installation)
- [Running the Project](#-running-the-project)
- [Usage Walkthrough](#-usage-walkthrough)
- [Smart Contract Functions Reference](#-smart-contract-functions-reference)
- [Events](#-events)
- [Security Considerations](#-security-considerations)
- [Contributing](#-contributing)
- [License](#-license)

---

## 🌐 Overview

The **Blockchain Attendance System** is a full-stack decentralized application (DApp) that records and manages student attendance using an Ethereum smart contract. The system eliminates the possibility of data manipulation by storing all attendance data on-chain.

Three distinct roles interact with the system:

| Role | Description |
|------|-------------|
| 👤 **Admin** | Deploys and owns the contract. Manages teachers, students, and courses. |
| 👨‍🏫 **Teacher** | Assigned to courses by Admin. Marks student attendance on the blockchain. |
| 🎓 **Student** | Enrolled in courses by Admin. Views their own attendance records and percentages. |

---

## ✨ Features

### 🔐 Admin Features
- Register teachers with their Ethereum wallet address
- Register students with their Ethereum wallet address
- Create and manage courses
- Assign teachers to specific courses
- Enroll students into courses

### 👨‍🏫 Teacher Features
- View all courses assigned to them
- View list of students enrolled in each course
- Mark student attendance (present/absent) by date (`YYYYMMDD` format)
- View attendance status and percentage for any student in their course

### 🎓 Student Features
- View all enrolled courses
- Check attendance status for any course on a specific date
- View complete attendance history for each course
- Calculate and display their attendance percentage per course

### 🔗 Blockchain Features
- Immutable attendance records stored on Ethereum
- Role-based access control using OpenZeppelin `Ownable`
- Wallet-based authentication via MetaMask
- Duplicate attendance prevention (one entry per student/course/date)
- On-chain event emission for all major actions
- Password hashing using `keccak256` for off-chain verification

---

## 🛠 Tech Stack

| Layer | Technology |
|-------|-----------|
| **Smart Contract** | Solidity `^0.8.20` |
| **Contract Framework** | Hardhat `^2.23.0` |
| **Contract Library** | OpenZeppelin Contracts `^5.3.0` |
| **Frontend** | Vanilla HTML, CSS, JavaScript |
| **Blockchain Library** | ethers.js `6.7.0` (CDN) |
| **Wallet** | MetaMask Browser Extension |
| **Local Network** | Hardhat Network (localhost `31337`) |
| **Testing** | Hardhat Toolbox (Mocha, Chai) |
| **Deployment** | Hardhat Deploy + Hardhat Ignition |

---

## 📁 Project Structure

```
BLC_Project/
│
├── contracts/
│   ├── AttendanceSystem.sol    # Main smart contract (470 lines)
│   └── Lock.sol                # Default Hardhat sample contract
│
├── frontend/
│   ├── index.html              # Login page (role-based: Admin/Teacher/Student)
│   ├── admin.html              # Admin dashboard (manage teachers, students, courses)
│   ├── teacher.html            # Teacher dashboard (mark attendance)
│   └── student.html            # Student dashboard (view attendance)
│
├── scripts/
│   └── deploy.js               # Deployment script for AttendanceSystem contract
│
├── test/
│   └── Lock.js                 # Hardhat test suite (default sample)
│
├── ignition/
│   └── modules/                # Hardhat Ignition deployment modules
│
├── artifacts/                  # Compiled contract artifacts (ABI + bytecode)
│   ├── contracts/
│   ├── build-info/
│   └── @openzeppelin/
│
├── cache/                      # Hardhat compilation cache
├── node_modules/               # Project dependencies
├── hardhat.config.js           # Hardhat configuration (Solidity 0.8.28)
├── package.json                # NPM dependencies
└── README.md                   # This file
```

---

## 🏗 Smart Contract Architecture

### Contract: `AttendanceSystem.sol`

**Inherits:** OpenZeppelin `Ownable`  
**Uses:** OpenZeppelin `ECDSA` (available for future signature verification)

### Data Structures

```solidity
struct Teacher {
    bytes32 id;              // keccak256 hash of teacher name
    string name;
    bytes32 passwordHash;    // keccak256 hash of password (off-chain verification)
    bytes32[] assignedCourses;
    address walletAddress;
    bool exists;
}

struct Student {
    bytes32 id;              // keccak256 hash of student name
    string name;
    bytes32 passwordHash;
    bytes32[] enrolledCourses;
    address walletAddress;
    bool exists;
}

struct Course {
    bytes32 id;              // keccak256 hash of course name
    string name;
    bytes32 assignedTeacherId;
    bool exists;
}

struct AttendanceRecord {
    uint date;               // YYYYMMDD format (e.g., 20240815)
    bool isPresent;
}
```

### Access Control Modifiers

| Modifier | Description |
|----------|-------------|
| `onlyOwner` | Inherited from OpenZeppelin — Admin only |
| `onlyTeacher(bytes32)` | Caller must be the teacher associated with the given ID |
| `onlyAssignedTeacherForCourse(bytes32)` | Caller must be the teacher assigned to the given course |
| `onlyExistingTeacher(bytes32)` | Validates teacher existence |
| `onlyExistingStudent(bytes32)` | Validates student existence |
| `onlyExistingCourse(bytes32)` | Validates course existence |

---

## 🖥 Frontend Pages

### `index.html` — Login Page
- Role selector: **Admin**, **Teacher**, **Student**
- Username + Password input fields
- **Connect Wallet** button (MetaMask integration via ethers.js)
- Off-chain credential verification → redirects to appropriate dashboard

### `admin.html` — Admin Dashboard
> Only accessible when connected with the **contract owner's** wallet address.

- **Add Teacher** — Enter name, wallet address, and password
- **Add Student** — Enter name, wallet address, and password
- **Add Course** — Enter course name
- **Assign Teacher to Course** — Match a teacher to a course by name
- **Enroll Student in Course** — Enroll a student in a course by name

### `teacher.html` — Teacher Dashboard
> Only accessible when connected with a **registered teacher's** wallet address.

- View all **assigned courses**
- Select a course to view its enrolled students
- **Mark Attendance** for individual students (present/absent + date)
- View **attendance percentage** for any student in the course

### `student.html` — Student Dashboard
> Only accessible when connected with a **registered student's** wallet address.

- View all **enrolled courses**
- Select a course to view attendance history
- Check attendance for a **specific date**
- View **overall attendance percentage** per course

---

## 📋 Prerequisites

Before you begin, ensure you have the following installed:

- **[Node.js](https://nodejs.org/)** v16 or higher
- **[npm](https://www.npmjs.com/)** v8 or higher
- **[MetaMask](https://metamask.io/)** browser extension installed and set up
- **[VS Code Live Server](https://marketplace.visualstudio.com/items?itemName=ritwickdey.LiveServer)** extension (or any HTTP server)
- **Git** (optional, for cloning)

---

## 📥 Installation

### 1. Clone the Repository

```bash
git clone https://github.com/your-username/BLC_Project.git
cd BLC_Project
```

### 2. Install Dependencies

```bash
npm install
```

---

## 🚀 Running the Project

### Step 1 — Configure MetaMask Network

Add the Hardhat local network to MetaMask:

> **Settings → Networks → Add a Network → Add Manually**

| Field | Value |
|-------|-------|
| Network Name | `Hardhat Local` |
| RPC URL | `http://127.0.0.1:8545` |
| Chain ID | `31337` |
| Currency Symbol | `ETH` |

> ⚠️ **If you already have a `Hardhat Local` network**, delete it and recreate it fresh each time to avoid nonce/connection issues.

### Step 2 — Start the Hardhat Local Node

Open a terminal in the project folder and run:

```bash
npx hardhat node
```

This starts a local Ethereum blockchain and outputs **20 test accounts** with their private keys. Keep this terminal running.

> 💡 **Account Guide for Testing:**
> - **Account #2 (index 2)** → Use as Admin (contract deployer)
> - **Account #4 (index 4)** → Use as Teacher
> - **Account #5 (index 5)** → Use as Student

### Step 3 — Deploy the Smart Contract

Open a **second terminal** in the project folder:

```bash
npx hardhat run scripts/deploy.js --network localhost
```

You will see output like:

```
Deploying AttendanceSystem contract...
AttendanceSystem deployed to: 0x5FbDB2315678afecb367f032d93F642f64180aa3
```

> 📌 **Note:** The default first-deploy address is always `0x5FbDB2315678afecb367f032d93F642f64180aa3` on a fresh local node. This address is already set in the frontend HTML files.  
> If yours is different, update `contractAddress` in all four HTML files.

### Step 4 — Open the Frontend

Open `frontend/index.html` using **VS Code Live Server** (right-click → *Open with Live Server*) or open directly in a browser via:

```
http://127.0.0.1:5500/frontend/index.html
```

---

## 🧭 Usage Walkthrough

### 👤 Logging in as Admin

1. Select the **Hardhat Local** network in MetaMask
2. Import **Account #2** from Hardhat output using its private key
3. Open `index.html` → Select role: **Admin**
4. Enter credentials:
   - **Username:** `admin`
   - **Password:** `adminpassword`
5. Click **Connect Wallet** → Approve in MetaMask
6. Click **Login** → Redirected to `admin.html`

### 🏗 Admin: Setting Up the System

From `admin.html`:

1. **Add a Teacher**
   - Enter teacher's name, their MetaMask wallet address (e.g., Account #4), and a password
   - Click **Add Teacher** → Confirm MetaMask transaction

2. **Add a Student**
   - Enter student's name, their MetaMask wallet address (e.g., Account #5), and a password
   - Click **Add Student** → Confirm MetaMask transaction

3. **Add a Course**
   - Enter a course name (e.g., `Blockchain 101`)
   - Click **Add Course** → Confirm MetaMask transaction

4. **Assign Teacher to Course**
   - Enter the teacher's name and course name (must match exactly as registered)
   - Click **Assign Teacher** → Confirm MetaMask transaction

5. **Enroll Student in Course**
   - Enter the student's name and course name
   - Click **Enroll Student** → Confirm MetaMask transaction

### 👨‍🏫 Logging in as Teacher

1. Switch MetaMask to **Account #4** (the teacher's wallet)
2. Go to `index.html` → Select role: **Teacher**
3. Enter the teacher's username (their name) and password
4. Click **Connect Wallet** → Click **Login**
5. You are redirected to `teacher.html`

From `teacher.html`:
- Select an assigned course
- View the list of enrolled students
- Select a student, pick a date, mark **Present** or **Absent**
- Click **Mark Attendance** → Confirm MetaMask transaction

### 🎓 Logging in as Student

1. Switch MetaMask to **Account #5** (the student's wallet)
2. Go to `index.html` → Select role: **Student**
3. Enter the student's username (their name) and password
4. Click **Connect Wallet** → Click **Login**
5. You are redirected to `student.html`

From `student.html`:
- View enrolled courses
- Check attendance history and percentage for each course
- Query a specific date to see if attendance was recorded

---

## 📖 Smart Contract Functions Reference

### Admin Functions (`onlyOwner`)

| Function | Parameters | Description |
|----------|-----------|-------------|
| `addTeacher` | `_id`, `_name`, `_passwordHash`, `_walletAddress` | Registers a new teacher |
| `addStudent` | `_id`, `_name`, `_passwordHash`, `_walletAddress` | Registers a new student |
| `addCourse` | `_id`, `_name` | Creates a new course |
| `assignTeacherToCourse` | `_teacherId`, `_courseId` | Assigns a teacher to a course |
| `enrollStudent` | `_studentId`, `_courseId` | Enrolls a student in a course |

### Teacher Functions

| Function | Parameters | Description |
|----------|-----------|-------------|
| `markAttendance` | `_studentId`, `_courseId`, `_date`, `_isPresent` | Marks attendance (assigned teacher only) |
| `getStudentAttendanceStatus` | `_studentId`, `_courseId`, `_date` | Gets attendance status for a student |
| `getStudentAttendancePercentage` | `_studentId`, `_courseId` | Gets attendance percentage for a student |

### Student Functions (Self-View)

| Function | Parameters | Description |
|----------|-----------|-------------|
| `getMyEnrolledCourses` | *(none)* | Returns list of enrolled course IDs |
| `getMyAttendanceStatus` | `_courseId`, `_date` | Returns attendance status for a specific date |
| `getMyAttendancePercentage` | `_courseId` | Returns attendance percentage in a course |
| `getAllMyAttendanceForCourse` | `_courseId` | Returns all attendance records for a course |

### Public View Functions

| Function | Parameters | Description |
|----------|-----------|-------------|
| `getTeacherDetails` | `_teacherId` | Returns full teacher struct |
| `getStudentDetails` | `_studentId` | Returns full student struct |
| `getCourseDetails` | `_courseId` | Returns full course struct |
| `getMyAssignedCourses` | *(none)* | Returns teacher's assigned course IDs |
| `getEnrolledStudentsForCourse` | `_courseId` | Returns array of enrolled student IDs |

### Helper Functions

| Function | Parameters | Description |
|----------|-----------|-------------|
| `generateId` | `_input` (string) | Returns `keccak256` hash of the input string — used for creating IDs |

---

## 📡 Events

The contract emits the following events for off-chain indexing and frontend listening:

| Event | Parameters | Triggered When |
|-------|-----------|----------------|
| `TeacherAdded` | `teacherId`, `name`, `walletAddress` | Admin adds a teacher |
| `StudentAdded` | `studentId`, `name`, `walletAddress` | Admin adds a student |
| `CourseAdded` | `courseId`, `name` | Admin creates a course |
| `TeacherAssignedToCourse` | `teacherId`, `courseId` | Admin assigns teacher to course |
| `StudentEnrolled` | `studentId`, `courseId` | Admin enrolls student in course |
| `AttendanceMarked` | `teacherId`, `studentId`, `courseId`, `date`, `isPresent` | Teacher marks attendance |

---

## 🔐 Security Considerations

- **Password Storage:** Passwords are stored as `keccak256` hashes on-chain. Actual login verification is performed off-chain in the frontend by comparing hashed inputs against stored hashes.
- **Wallet-Based Authorization:** All sensitive on-chain operations require the caller's wallet address to match the registered address for that role — providing cryptographic proof of identity.
- **Duplicate Prevention:** The `attendanceMarked` mapping prevents marking attendance more than once for the same student/course/date combination.
- **Owner Privileges:** The contract uses OpenZeppelin's `Ownable` pattern, restricting admin functions to the deployer's wallet only.
- **Local Network Only:** This project is configured for a local Hardhat network. For production use, configure a testnet or mainnet in `hardhat.config.js` and handle wallet security appropriately.

> ⚠️ **Warning:** Never share or commit private keys. The private keys shown in `npx hardhat node` output are for local development only and are publicly known.

---

## 🧪 Running Tests

The project includes a default Hardhat test suite for the `Lock.sol` contract.

```bash
npx hardhat test
```

Expected output:
```
  Lock
    Deployment
      ✔ Should set the right unlockTime
      ✔ Should set the right owner
      ✔ Should receive and store the funds to lock
      ✔ Should fail if the unlockTime is not in the future

    Withdrawals
      Validations
        ✔ Should revert with the right error if called too soon
        ✔ Should revert with the right error if called from another account
        ✔ Shouldn't fail if the unlockTime has arrived and the owner calls it
      Events
        ✔ Should emit an event on withdrawals
      Transfers
        ✔ Should transfer the funds to the owner

  9 passing
```

> 📝 **Note:** Tests for `AttendanceSystem.sol` can be added in the `test/` directory following the same Mocha/Chai pattern.

---

## 🔧 Troubleshooting

| Problem | Solution |
|---------|----------|
| MetaMask shows wrong nonce | Delete and recreate the Hardhat Local network in MetaMask |
| "Contract not deployed" error | Make sure `npx hardhat node` is running and re-run `deploy.js` |
| Admin login fails | Ensure you're connected with Account #2 (the deployer wallet) |
| Teacher/Student login fails | Ensure the correct wallet account is active in MetaMask |
| Transactions pending forever | Reset MetaMask account activity: Settings → Advanced → Clear Activity |
| `contractAddress` mismatch | Copy the deployed address from terminal and update it in all HTML files |

---

## 🤝 Contributing

Contributions are welcome! To contribute:

1. Fork the repository
2. Create a new feature branch: `git checkout -b feature/your-feature-name`
3. Commit your changes: `git commit -m 'Add: your feature description'`
4. Push to the branch: `git push origin feature/your-feature-name`
5. Open a Pull Request

---

## 📄 License

This project is licensed under the **MIT License**.  
See the [LICENSE](LICENSE) file for details.

---

<div align="center">

Built with ❤️ using **Solidity**, **Hardhat**, and **MetaMask**

</div>