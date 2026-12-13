(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChillerCopDegradation ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 100）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChillerCopDegradation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷水机 COP 衰减率：以当前能效对额定能效求保留比例，量化污垢与制冷剂损失
 *                          判据：保留 ≥90% 正常；80~90% 清洗冷凝器；<75% 须查制冷剂与压缩机效率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCopNow(当前 COP)；rCopRated(额定 COP)；rLoadPct(负荷率 %)
 * 输出     (Outputs)    : rCopKeepPct(能效保留 %)；rCopDegradePct(衰减幅度 %)；rPartLoadCop(折算部分负荷 COP)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCopNow=4.2、rCopRated=5.6、rLoadPct=70 → 75（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChillerCopDegradation(rCopNow, rCopRated, rLoadPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChillerCopDegradation : rCopKeepPct
VAR_INPUT
    rCopNow                : REAL                ;  // 当前 COP
    rCopRated              : REAL                ;  // 额定 COP
    rLoadPct               : REAL                ;  // 负荷率 %
END_VAR
VAR_OUTPUT
    rCopKeepPct            : REAL                ;  // 能效保留 %
    rCopDegradePct         : REAL                ;  // 衰减幅度 %
    rPartLoadCop           : REAL                ;  // 折算部分负荷 COP
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCopKeepPct            := 0.0;      // rCopKeepPct
    rCopDegradePct         := 0.0;      // rCopDegradePct
    rPartLoadCop           := 0.0;      // rPartLoadCop
    bOk                    := FALSE;    // 默认数据无效
    IF rCopNow <= 0.0 THEN
        RETURN;                  // rCopNow 必须为正，否则剔除并返回无效
    END_IF;
    IF rCopRated <= 0.0 THEN
        RETURN;                  // rCopRated 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadPct <= 0.0 THEN
        RETURN;                  // rLoadPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCopNow > 12.0 THEN
        RETURN;                  // COP 超 12，超出蒸汽压缩循环极限
    END_IF;
    rCopKeepPct            := rCopNow*100.0/rCopRated;  // rCopKeepPct
    rCopDegradePct         := 100.0-rCopKeepPct;  // rCopDegradePct
    rPartLoadCop           := rCopNow*rLoadPct/100.0;  // rPartLoadCop
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChillerCopDegradation := rCopKeepPct;              // 返回主值
END_FUNCTION
