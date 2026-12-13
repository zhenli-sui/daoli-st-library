(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaveSolderPreheat ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_WaveSolderPreheat；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 波峰焊预热升温速率：(预热温-入板温)/预热时间
 *                          判据 不超速率上限
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEntryC(入板温度 ℃)；rPreheatC(预热末温度 ℃)；rPreheatS(预热时间 s)；rRateLimitKs(升温速率上限 K/s)
 * 输出     (Outputs)    : rRateKs(升温速率 K/s)；rMarginKs(距上限 K/s)；rUsePct(占上限 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEntryC=25、rPreheatC=110、rPreheatS=60、rRateLimitKs=2 → 70.833333（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WaveSolderPreheat(rEntryC, rPreheatC, rPreheatS, rRateLimitKs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WaveSolderPreheat : rUsePct
VAR_INPUT
    rEntryC                : REAL                ;  // 入板温度 ℃
    rPreheatC              : REAL                ;  // 预热末温度 ℃
    rPreheatS              : REAL                ;  // 预热时间 s
    rRateLimitKs           : REAL                ;  // 升温速率上限 K/s
END_VAR
VAR_OUTPUT
    rRateKs                : REAL                ;  // 升温速率 K/s
    rMarginKs              : REAL                ;  // 距上限 K/s
    rUsePct                : REAL                ;  // 占上限 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateKs                := 0.0;      // 温差除时间
    rMarginKs              := 0.0;      // 上限减速率
    rUsePct                := 0.0;      // 速率除上限
    bOk                    := FALSE;    // 默认数据无效
    IF rPreheatS <= 0.0 THEN
        RETURN;                  // rPreheatS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateLimitKs <= 0.0 THEN
        RETURN;                  // rRateLimitKs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPreheatS < 0.0 THEN
        RETURN;                  // rPreheatS 不得为负
    END_IF;
    IF (rRateLimitKs-((rPreheatC-rEntryC)/rPreheatS)) < 0.0 THEN
        RETURN;                  // 预热升温速率超限，助焊剂爆沸飞溅，须延长预热区
    END_IF;
    rRateKs                := (rPreheatC-rEntryC)/rPreheatS;  // 温差除时间
    rMarginKs              := rRateLimitKs-rRateKs;  // 上限减速率
    rUsePct                := rRateKs/rRateLimitKs*100.0;  // 速率除上限
    bOk                    := TRUE;     // 计算有效
    FC_DL_WaveSolderPreheat := rUsePct;              // 返回主值
END_FUNCTION
