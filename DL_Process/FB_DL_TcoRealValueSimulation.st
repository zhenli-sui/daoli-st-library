(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TcoRealValueSimulation
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU RealValueSimulation ｜ License MIT
 *                         来源文件：src/TcOpen.Hammer/TcOpenHammer/TcOpenHammer/PlcHammer/POUs/Data/RealValueSimulation.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK RealValueSimulation
VAR_INPUT
    inMinValue : REAL;
    inMaxValue : REAL;
END_VAR
VAR_IN_OUT
    inoutValue : REAL;
END_VAR
VAR
	_dc : LREAL :=5.4;
    _min : REAL;
    _max : REAL;
    _p1 : LREAL := 2;
    _p2 : LREAL := 3.5;
    _x0 : LREAL;
    _x1 : LREAL;
    _pm : LREAL;
	_ex : LREAL;
END_VAR
_ex := EXPT(10, _dc);
_x0 := inoutValue * _ex;

IF _x0 = 0 THEN
    _x0 := (inMaxValue + inMinValue) / 2 * _ex;
END_IF

_min := inMinValue * _ex;
_max := inMaxValue * _ex;
_pm := (_max - _min);
_x1 := _min + (Tc2_Math.LMOD((_x0 * _p1 + _p2), _pm));

inoutValue := Tc2_Math.LTRUNC(_x1 / _ex);
END_FUNCTION_BLOCK
