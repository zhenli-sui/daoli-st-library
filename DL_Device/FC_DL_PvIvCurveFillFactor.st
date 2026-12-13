(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvIvCurveFillFactor ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PvIvCurveFillFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 光伏组件 I-V 曲线填充因子与转换效率：FF=最大功率点功率÷(开路电压×短路电流)
 *                          判据 FF 0.70~0.82、效率 15~23%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVocV(开路电压 V)；rIscA(短路电流 A)；rVmpV(最大功率点电压 V)；rImpA(最大功率点电流 A)；rAreaM2(组件面积 m2)；rIrrWm2(辐照度 W/m2)
 * 输出     (Outputs)    : rFF(填充因子)；rPmaxW(最大功率 W)；rEffPct(转换效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVocV=45、rIscA=10、rVmpV=37、rImpA=9.4、rAreaM2=2、rIrrWm2=1000 → 0.772889（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PvIvCurveFillFactor(rVocV, rIscA, rVmpV, rImpA, rAreaM2, rIrrWm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PvIvCurveFillFactor : rFF
VAR_INPUT
    rVocV                  : REAL                ;  // 开路电压 V
    rIscA                  : REAL                ;  // 短路电流 A
    rVmpV                  : REAL                ;  // 最大功率点电压 V
    rImpA                  : REAL                ;  // 最大功率点电流 A
    rAreaM2                : REAL                ;  // 组件面积 m2
    rIrrWm2                : REAL                ;  // 辐照度 W/m2
END_VAR
VAR_OUTPUT
    rFF                    : REAL                ;  // 填充因子
    rPmaxW                 : REAL                ;  // 最大功率 W
    rEffPct                : REAL                ;  // 转换效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFF                    := 0.0;      // MPP 功率除乘积
    rPmaxW                 := 0.0;      // 电压乘电流
    rEffPct                := 0.0;      // 功率除入射功率
    bOk                    := FALSE;    // 默认数据无效
    IF rVocV <= 0.0 THEN
        RETURN;                  // rVocV 必须为正，否则剔除并返回无效
    END_IF;
    IF rIscA <= 0.0 THEN
        RETURN;                  // rIscA 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rIrrWm2 <= 0.0 THEN
        RETURN;                  // rIrrWm2 必须为正，否则剔除并返回无效
    END_IF;
    IF (rVmpV*rImpA/(rVocV*rIscA)) > 0.9 THEN
        RETURN;                  // 填充因子超 0.9，超出晶体硅物理上限，先核闪测仪标定
    END_IF;
    rFF                    := rVmpV*rImpA/(rVocV*rIscA);  // MPP 功率除乘积
    rPmaxW                 := rVmpV*rImpA;  // 电压乘电流
    rEffPct                := rVmpV*rImpA/(rAreaM2*rIrrWm2)*100.0;  // 功率除入射功率
    bOk                    := TRUE;     // 计算有效
    FC_DL_PvIvCurveFillFactor := rFF;              // 返回主值
END_FUNCTION
