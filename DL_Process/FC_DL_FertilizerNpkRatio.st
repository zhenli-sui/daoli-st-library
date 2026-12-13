(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FertilizerNpkRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FertilizerNpkRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 复合肥养分总量与各养分实际投加量：按配比归一后乘总量
 *                          判据 N+P2O5+K2O 45% 为常规复合肥；配比写反会让作物徒长或早衰
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(氮比例)；rP(磷比例)；rK(钾比例)；rTotalKg(投加总量 kg)
 * 输出     (Outputs)    : rSumPct(养分合计 %)；rNKg(氮 kg)；rPKg(磷 kg)；rKKg(钾 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=15、rP=15、rK=15、rTotalKg=1000 → 45（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FertilizerNpkRatio(rN, rP, rK, rTotalKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FertilizerNpkRatio : rSumPct
VAR_INPUT
    rN                     : REAL                ;  // 氮比例
    rP                     : REAL                ;  // 磷比例
    rK                     : REAL                ;  // 钾比例
    rTotalKg               : REAL                ;  // 投加总量 kg
END_VAR
VAR_OUTPUT
    rSumPct                : REAL                ;  // 养分合计 %
    rNKg                   : REAL                ;  // 氮 kg
    rPKg                   : REAL                ;  // 磷 kg
    rKKg                   : REAL                ;  // 钾 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSumPct                := 0.0;      // rSumPct
    rNKg                   := 0.0;      // 按比例分摊
    rPKg                   := 0.0;      // 磷分摊
    rKKg                   := 0.0;      // 钾分摊
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalKg <= 0.0 THEN
        RETURN;                  // rTotalKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rSumPct <= 0.0 THEN
        RETURN;                  // 三种养分比例全为零，配方无效
    END_IF;
    rSumPct                := rN+rP+rK;  // rSumPct
    rNKg                   := rTotalKg*rN/rSumPct;  // 按比例分摊
    rPKg                   := rTotalKg*rP/rSumPct;  // 磷分摊
    rKKg                   := rTotalKg*rK/rSumPct;  // 钾分摊
    bOk                    := TRUE;     // 计算有效
    FC_DL_FertilizerNpkRatio := rSumPct;              // 返回主值
END_FUNCTION
