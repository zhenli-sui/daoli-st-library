(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SugarSyrupPurityCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   糖浆纯度核算。
 *   由糖浆锤度（Brix）与糖度（Pol）算出纯度百分比，
 *   纯度低于下限提示结晶困难，需要调整澄清或脱色工序。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据制糖纯度定义：纯度 = 糖度/锤度 × 100
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 锤度 0..100 °Bx；糖度 0..100 °Pol；纯度下限 0..100 %
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rBrix             : REAL ｜ 糖浆锤度 °Bx
// [IN] rPol              : REAL ｜ 糖浆糖度 °Pol
// [IN] rMinPurityPct     : REAL ｜ 纯度下限 %
// [OUT] rPurityPct        : REAL ｜ 纯度 %
// [OUT] bLow              : BOOL ｜ 低于下限
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: Purity=Pol/Brix*100
// 调用示例 / usage:
//   rP := FC_DL_SugarSyrupPurityCalc(62.0, 54.0, 85.0, rP2, bLow, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SugarSyrupPurityCalc : REAL
VAR_INPUT
    rBrix         : REAL   ; // 糖浆锤度 °Bx
    rPol          : REAL   ; // 糖浆糖度 °Pol
    rMinPurityPct : REAL   ; // 纯度下限 %

END_VAR
VAR_OUTPUT
    rPurityPct    : REAL   ; // 纯度 %
    bLow          : BOOL   ; // 低于下限
    bOk           : BOOL   ; // 参数合法

END_VAR
        rPurityPct := 0.0;
        bLow := FALSE;
        bOk := FALSE;
        (* 锤度为零说明取样或折光仪异常 *)
        IF rBrix <= 0.0 THEN
            RETURN;
        END_IF;
        IF (rPol < 0.0) OR (rPol > rBrix) THEN
            RETURN;
        END_IF;
        rPurityPct := rPol / rBrix * 100.0;
        bLow := rPurityPct < rMinPurityPct;
        bOk := TRUE;
        FC_DL_SugarSyrupPurityCalc := rPurityPct;
END_FUNCTION
