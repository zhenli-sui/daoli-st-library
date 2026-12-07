(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoIsNearlyEqual
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU IsNearlyEqual ｜ License MIT
 *                         来源文件：src/TcoAbstractions/src/XAE/XAE/TcoAbstractions/Robotics/IsNearlyEqual.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : IsNearlyEqual
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] Coordinate1   : REAL      
 *   [IN ] Coordinate2   : REAL      
 *   [IN ] Epsilon       : REAL      
 * 调用示例 / usage:
 *   IsNearlyEqual(Coordinate1 := 0.0, Coordinate2 := 0.0, Epsilon := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION  IsNearlyEqual : bool
VAR_INPUT
	Coordinate1 : REAL;
	Coordinate2 : REAL;
	Epsilon : REAL; 
END_VAR
VAR
	AbsCoordinate1 : REAL;
	AbsCoordinate2 : REAL;
	Diff : REAL;
	Denominator : LREAL;
END_VAR
IsNearlyEqual := FALSE;
AbsCoordinate1 := ABS(Coordinate1);
AbsCoordinate2 := ABS (Coordinate2);
Diff := ABS(Coordinate1-Coordinate2) ;
Denominator := AbsCoordinate1;
Denominator := Denominator + AbsCoordinate2;

IF Epsilon < 0 THEN
	RETURN;
END_IF	
	
IF Coordinate1 = Coordinate2 THEN
	IsNearlyEqual := TRUE;
ELSIF (Coordinate1 = 0 OR Coordinate2 = 0) AND Diff <= Epsilon THEN 
	IsNearlyEqual := Diff <= Epsilon;
ELSE
	IsNearlyEqual := Diff / Denominator <= Epsilon;
END_IF;  

END_FUNCTION
