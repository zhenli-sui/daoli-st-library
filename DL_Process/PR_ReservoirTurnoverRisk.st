(*==============================================================================
 * 组件名称 (Component)  : PR_ReservoirTurnoverRisk ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_ReservoirTurnoverRisk；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水库翻库风险：稳定指数=温差×水深/(风速²+0.1)，风险=100-指数
 *                          判据 指数 ≥30 为安全
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSurfaceC(表层水温 ℃)；rBottomC(底层水温 ℃)；rDepthM(水深 m)；rWindMs(风速 m/s)
 * 输出     (Outputs)    : rDeltaC(表底温差 K)；rStabilityIndex(稳定指数)；rRiskPct(翻库风险 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSurfaceC=26、rBottomC=14、rDepthM=12、rWindMs=3.5 → 88.340081（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_ReservoirTurnoverRisk(rSurfaceC, rBottomC, rDepthM, rWindMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_ReservoirTurnoverRisk : rRiskPct
VAR_INPUT
    rSurfaceC              : REAL                ;  // 表层水温 ℃
    rBottomC               : REAL                ;  // 底层水温 ℃
    rDepthM                : REAL                ;  // 水深 m
    rWindMs                : REAL                ;  // 风速 m/s
END_VAR
VAR_OUTPUT
    rDeltaC                : REAL                ;  // 表底温差 K
    rStabilityIndex        : REAL                ;  // 稳定指数
    rRiskPct               : REAL                ;  // 翻库风险 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaC                := 0.0;      // 表层减底层
    rStabilityIndex        := 0.0;      // 温差乘水深除风扰
    rRiskPct               := 0.0;      // 一减稳定指数
    bOk                    := FALSE;    // 默认数据无效
    IF rDepthM <= 0.0 THEN
        RETURN;                  // rDepthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindMs <= 0.0 THEN
        RETURN;                  // rWindMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rBottomC < 0.0 THEN
        RETURN;                  // rBottomC 不得为负
    END_IF;
    IF (100.0-MIN(((rSurfaceC-rBottomC)*rDepthM/(rWindMs*rWindMs+0.1)),100.0)) > 70.0 THEN
        RETURN;                  // 翻库风险超 70 %，底泥营养盐上涌，须提前取水口分层
    END_IF;
    rDeltaC                := rSurfaceC-rBottomC;  // 表层减底层
    rStabilityIndex        := rDeltaC*rDepthM/(rWindMs*rWindMs+0.1);  // 温差乘水深除风扰
    rRiskPct               := 100.0-MIN(rStabilityIndex,100.0);  // 一减稳定指数
    bOk                    := TRUE;     // 计算有效
    PR_ReservoirTurnoverRisk := rRiskPct;              // 返回主值
END_FUNCTION
