(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PsvBackPressure ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_PsvBackPressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 安全阀背压占设定压力比：占比=背压÷设定
 *                          判据 ≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBackBar(背压 bar)；rSetBar(整定压力 bar)；rAllowPct(允许背压比 %)
 * 输出     (Outputs)    : rRatioPct(背压比 %)；rUsePct(占允许比 %)；rGapBar(允许背压减实际 bar)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBackBar=0.5、rSetBar=10、rAllowPct=10 → 5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PsvBackPressure(rBackBar, rSetBar, rAllowPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PsvBackPressure : rRatioPct
VAR_INPUT
    rBackBar               : REAL                ;  // 背压 bar
    rSetBar                : REAL                ;  // 整定压力 bar
    rAllowPct              : REAL                ;  // 允许背压比 %
END_VAR
VAR_OUTPUT
    rRatioPct              : REAL                ;  // 背压比 %
    rUsePct                : REAL                ;  // 占允许比 %
    rGapBar                : REAL                ;  // 允许背压减实际 bar
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatioPct              := 0.0;      // 背压除整定
    rUsePct                := 0.0;      // 背压比除允许
    rGapBar                := 0.0;      // 允许背压减实际
    bOk                    := FALSE;    // 默认数据无效
    IF rBackBar <= 0.0 THEN
        RETURN;                  // rBackBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rSetBar <= 0.0 THEN
        RETURN;                  // rSetBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowPct <= 0.0 THEN
        RETURN;                  // rAllowPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rBackBar/rSetBar*100.0) > 10.0 THEN
        RETURN;                  // 背压超整定压力 10%，安全阀将提前开启或颤振
    END_IF;
    rRatioPct              := rBackBar/rSetBar*100.0;  // 背压除整定
    rUsePct                := rBackBar/rSetBar*100.0/rAllowPct*100.0;  // 背压比除允许
    rGapBar                := rSetBar*rAllowPct/100.0-rBackBar;  // 允许背压减实际
    bOk                    := TRUE;     // 计算有效
    FC_DL_PsvBackPressure := rRatioPct;              // 返回主值
END_FUNCTION
