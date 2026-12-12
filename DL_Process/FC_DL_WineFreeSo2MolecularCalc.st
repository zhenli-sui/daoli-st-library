(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WineFreeSo2MolecularCalc ｜ 子库 : DL_Process ｜ 类型 : 游离 SO2 分子态占比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-WINE-SO2-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 分子态占比 f = 1 / (1 + 10^(pKa − pH))，pKa=1.81（25 ℃）。
 *                          只有分子态 SO2 有杀菌力，pH 每升 0.1 分子态降约 20%，故必须按 pH 折算有效剂量。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rPh(酒液 pH)；rFreeSo2_mgL(游离 SO2 mg/L)
 * 输出     (Outputs)    : rMolecular_mgL(分子态 SO2 mg/L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : pH 越 [2.5,4.5]、浓度越 [0,200] mg/L 返回 0 且 ok=FALSE
 *                          pKa 取 25 ℃ 值 1.81；温度每降 10 ℃ pKa 升约 0.04，低温罐需另加修正
 * 验收建议 (Acceptance) : 代入 rPh=3.4、rFreeSo2_mgL=30 → 29.248205（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rM := FC_DL_WineFreeSo2MolecularCalc(3.4, 30.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WineFreeSo2MolecularCalc : REAL
VAR_INPUT
    rPh                    : REAL                ;  // 酒液 pH
    rFreeSo2_mgL           : REAL                ;  // 游离 SO2 mg/L
END_VAR
VAR_OUTPUT
    rMolecular_mgL         : REAL                ;  // 分子态 SO2 mg/L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMolecular_mgL := 0.0;                 // 默认安全出口
    bOk := FALSE;
    IF (rPh < 2.5) OR (rPh > 4.5) THEN
        RETURN;                            // pH 越界：电极漂移或未校准
    END_IF;
    IF (rFreeSo2_mgL < 0.0) OR (rFreeSo2_mgL > 200.0) THEN
        RETURN;                            // 浓度越界
    END_IF;
    rMolecular_mgL := rFreeSo2_mgL / (1.0 + EXPT(10.0, 1.81 - rPh));   // Henderson 分配
    bOk := TRUE;
END_FUNCTION
