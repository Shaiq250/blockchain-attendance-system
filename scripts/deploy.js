// We require the Hardhat Runtime Environment explicitly here. This is optional
// but useful for running the script in a standalone fashion through `node <script>`.
//
// You can also run a script with `npx hardhat run <script>`. If you do that, Hardhat
// will compile your contracts, add the Hardhat Runtime Environment's members to the
// global scope, and execute the script.
const hre = require("hardhat");

async function main() {
  console.log("Deploying AttendanceSystem contract...");

  // Get the ContractFactory for AttendanceSystem
  // HRE (Hardhat Runtime Environment) injects 'ethers'
  const AttendanceSystem = await hre.ethers.getContractFactory("AttendanceSystem");

  // Deploy the contract
  // The constructor for AttendanceSystem doesn't take arguments,
  // but if it did, you would pass them here: deploy(arg1, arg2, ...)
  const attendanceSystem = await AttendanceSystem.deploy();

  // Wait for the deployment transaction to be mined
  await attendanceSystem.waitForDeployment();

  // Get the deployed contract address
  const contractAddress = await attendanceSystem.getAddress();

  console.log(`AttendanceSystem deployed to: ${contractAddress}`);
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});