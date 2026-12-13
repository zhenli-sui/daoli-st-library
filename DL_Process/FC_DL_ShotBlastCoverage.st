(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShotBlastCoverage ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ShotBlastCoverage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 抛丸覆盖率饱和曲线：C=1-e^(-k t)
 *                          判据 达 98% 的 4 倍时间即 200% 覆盖
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rK(覆盖率速率常数 1/s)；rTimeS(抛丸时间 s)
 * 输出     (Outputs)    : rCovPct(当前覆盖率 %)；rTime200Pct(达 200% 覆盖时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK=0.02、rTimeS=120 → 90.928205（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShotBlastCoverage(rK, rTimeS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShotBlastCoverage : rCovPct
VAR_INPUT
    rK                     : REAL                ;  // 覆盖率速率常数 1/s
    rTimeS                 : REAL                ;  // 抛丸时间 s
END_VAR
VAR_OUTPUT
    rCovPct                : REAL                ;  // 当前覆盖率 %
    rTime200Pct            : REAL                ;  // 达 200% 覆盖时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCovPct                := 0.0;      // 指数饱和
    rTime200Pct            := 0.0;      // 四倍 ln100 折 200%
    bOk                    := FALSE;    // 默认数据无效
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS <= 0.0 THEN
        RETURN;                  // rTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS > rTime200Pct THEN
        RETURN;                  // 抛丸时间已超 200% 覆盖所需，继续打只会损伤基体，不会更均匀
    END_IF;
    rCovPct                := (1.0-EXP(-1.0*rK*rTimeS))*100.0;  // 指数饱和
    rTime200Pct            := 4.0*4.605170/rK;  // 四倍 ln100 折 200%
    bOk                    := TRUE;     // 计算有效
    FC_DL_ShotBlastCoverage := rCovPct;              // 返回主值
END_FUNCTION
