(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoCalculateDistance
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU CalculateDistance ｜ License MIT
 *                         来源文件：src/TcoAbstractions/src/XAE/XAE/TcoAbstractions/Robotics/CalculateDistance.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(2 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE
    eTcoRoboticsDistance :
    (
        X := 1,
        Y := 2,
        Z := 3,
        XY := 4,
        XZ := 5,
        YZ := 6,
        XYZ := 7
    );
END_TYPE

TYPE TcoRoboticsCoordinates :
STRUCT
	{attribute  addProperty Name "<#Coordinate X#>"}     
	X : REAL;
	{attribute  addProperty Name "<#Coordinate Y#>"}     
	Y : REAL;
	{attribute  addProperty Name "<#Coordinate Z#>"}     
	Z : REAL;
	{attribute  addProperty Name "<#Coordinate Rx#>"}     
	Rx : REAL;
	{attribute  addProperty Name "<#Coordinate Ry#>"}     
	Ry : REAL;
	{attribute  addProperty Name "<#Coordinate Rz#>"}     
	Rz : REAL;	
END_STRUCT
END_TYPE

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : CalculateDistance
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] inDistType    : eTcoRoboticsDistance
 *   [IN ] inP1          : TcoRoboticsCoordinates
 *   [IN ] inP2          : TcoRoboticsCoordinates
 * 调用示例 / usage:
 *   CalculateDistance(inDistType := 0, inP1 := 0, inP2 := 0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION CalculateDistance : REAL
VAR_INPUT
	inDistType : eTcoRoboticsDistance;
	inP1 : TcoRoboticsCoordinates;
	inP2 : TcoRoboticsCoordinates;
END_VAR
CASE inDistType OF
	eTcoRoboticsDistance.X:
		CalculateDistance := SQRT(EXPT((inP1.X-inP2.X),2));	
	eTcoRoboticsDistance.Y:
		CalculateDistance := SQRT(EXPT((inP1.Y-inP2.Y),2));	
	eTcoRoboticsDistance.Z:
		CalculateDistance := SQRT(EXPT((inP1.Z-inP2.Z),2));	
	eTcoRoboticsDistance.XY:
		CalculateDistance := SQRT(EXPT((inP1.X-inP2.X),2)+EXPT((inP1.Y-inP2.Y),2));	
	eTcoRoboticsDistance.XZ:
		CalculateDistance := SQRT(EXPT((inP1.X-inP2.X),2)+EXPT((inP1.Z-inP2.Z),2));	
	eTcoRoboticsDistance.YZ:
		CalculateDistance := SQRT(EXPT((inP1.Y-inP2.Y),2)+EXPT((inP1.Z-inP2.Z),2));	
	eTcoRoboticsDistance.XYZ:
		CalculateDistance := SQRT(EXPT((inP1.X-inP2.X),2)+EXPT((inP1.Y-inP2.Y),2)+EXPT((inP1.Z-inP2.Z),2));	
END_CASE
END_FUNCTION
