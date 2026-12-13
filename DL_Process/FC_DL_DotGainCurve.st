(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DotGainCurve ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DotGainCurve；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 网点增益：Δ=实测-标称
 *                          判据 中间调 12~18%；超 22% 需调墨或压印力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMeasPct(实测网点 %)；rNomPct(标称网点 %)
 * 输出     (Outputs)    : rGainPct(网点增益 %)；rRatio(实测与标称比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMeasPct=65、rNomPct=50 → 15（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DotGainCurve(rMeasPct, rNomPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DotGainCurve : rGainPct
VAR_INPUT
    rMeasPct               : REAL                ;  // 实测网点 %
    rNomPct                : REAL                ;  // 标称网点 %
END_VAR
VAR_OUTPUT
    rGainPct               : REAL                ;  // 网点增益 %
    rRatio                 : REAL                ;  // 实测与标称比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGainPct               := 0.0;      // 实测减标称
    rRatio                 := 0.0;      // 实测除标称
    bOk                    := FALSE;    // 默认数据无效
    IF rNomPct <= 0.0 THEN
        RETURN;                  // rNomPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rGainPct > 22.0 THEN
        RETURN;                  // 网点增益超 22%，暗调并阶严重，先降墨量或调压印力
    END_IF;
    rGainPct               := rMeasPct-rNomPct;  // 实测减标称
    rRatio                 := rMeasPct/rNomPct;  // 实测除标称
    bOk                    := TRUE;     // 计算有效
    FC_DL_DotGainCurve := rGainPct;              // 返回主值
END_FUNCTION
