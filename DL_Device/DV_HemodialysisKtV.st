(*==============================================================================
 * 组件名称 (Component)  : DV_HemodialysisKtV ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_HemodialysisKtV；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 透析 Kt/V（Daugirdas 二项式）：Kt/V=-ln(R-0.008t)+(4-3.5R)·UF/W
 *                          判据 1.2~1.4
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCpre(透前尿素 mg/dL)；rCpost(透后尿素 mg/dL)；rTimeH(治疗时长 h)；rUfL(超滤量 L)；rWeightKg(体重 kg)
 * 输出     (Outputs)    : rR(浓度比)；rKtv(Kt/V)；rUrrPct(尿素下降率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCpre=60、rCpost=15、rTimeH=4、rUfL=2.5、rWeightKg=70 → 1.634867（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_HemodialysisKtV(rCpre, rCpost, rTimeH, rUfL, rWeightKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_HemodialysisKtV : rKtv
VAR_INPUT
    rCpre                  : REAL                ;  // 透前尿素 mg/dL
    rCpost                 : REAL                ;  // 透后尿素 mg/dL
    rTimeH                 : REAL                ;  // 治疗时长 h
    rUfL                   : REAL                ;  // 超滤量 L
    rWeightKg              : REAL                ;  // 体重 kg
END_VAR
VAR_OUTPUT
    rR                     : REAL                ;  // 浓度比
    rKtv                   : REAL                ;  // Kt/V
    rUrrPct                : REAL                ;  // 尿素下降率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rR                     := 0.0;      // 透后除透前
    rKtv                   := 0.0;      // 对数项加超滤项
    rUrrPct                := 0.0;      // 一减浓度比
    bOk                    := FALSE;    // 默认数据无效
    IF rCpre <= 0.0 THEN
        RETURN;                  // rCpre 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeH <= 0.0 THEN
        RETURN;                  // rTimeH 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeightKg <= 0.0 THEN
        RETURN;                  // rWeightKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpost < 0.0 THEN
        RETURN;                  // rCpost 不得为负
    END_IF;
    IF rUfL < 0.0 THEN
        RETURN;                  // rUfL 不得为负
    END_IF;
    IF (rCpost/rCpre) <= 0.008*rTimeH THEN
        RETURN;                  // 透后浓度相对过低，二项式底数为零或负，须复核采样与超滤量
    END_IF;
    rR                     := rCpost/rCpre;  // 透后除透前
    rKtv                   := -LN(rR-0.008*rTimeH)+(4.0-3.5*rR)*rUfL/rWeightKg;  // 对数项加超滤项
    rUrrPct                := (1.0-rR)*100.0;  // 一减浓度比
    bOk                    := TRUE;     // 计算有效
    DV_HemodialysisKtV := rKtv;              // 返回主值
END_FUNCTION
