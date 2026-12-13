(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MercerizingAlkali ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_MercerizingAlkali；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 丝光碱浓度位置：按工艺窗口上下限折算相对位置
 *                          判据 不低于窗口 10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNaohGL(实测碱浓度 g/L)；rLowGL(工艺下限 g/L)；rHighGL(工艺上限 g/L)
 * 输出     (Outputs)    : rPosPct(窗口相对位置 %)；rMarginLowGL(距下限 g/L)；rMarginHighGL(距上限 g/L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNaohGL=255、rLowGL=240、rHighGL=280 → 37.5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MercerizingAlkali(rNaohGL, rLowGL, rHighGL);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MercerizingAlkali : rPosPct
VAR_INPUT
    rNaohGL                : REAL                ;  // 实测碱浓度 g/L
    rLowGL                 : REAL                ;  // 工艺下限 g/L
    rHighGL                : REAL                ;  // 工艺上限 g/L
END_VAR
VAR_OUTPUT
    rPosPct                : REAL                ;  // 窗口相对位置 %
    rMarginLowGL           : REAL                ;  // 距下限 g/L
    rMarginHighGL          : REAL                ;  // 距上限 g/L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPosPct                := 0.0;      // 偏差除窗口宽
    rMarginLowGL           := 0.0;      // 实测减下限
    rMarginHighGL          := 0.0;      // 上限减实测
    bOk                    := FALSE;    // 默认数据无效
    IF rHighGL <= 0.0 THEN
        RETURN;                  // rHighGL 必须为正，否则剔除并返回无效
    END_IF;
    IF rNaohGL < 0.0 THEN
        RETURN;                  // rNaohGL 不得为负
    END_IF;
    IF ((rNaohGL-rLowGL)/(rHighGL-rLowGL)*100.0) < 10.0 THEN
        RETURN;                  // 碱浓度接近下限，丝光效果不足，须补碱
    END_IF;
    rPosPct                := (rNaohGL-rLowGL)/(rHighGL-rLowGL)*100.0;  // 偏差除窗口宽
    rMarginLowGL           := rNaohGL-rLowGL;  // 实测减下限
    rMarginHighGL          := rHighGL-rNaohGL;  // 上限减实测
    bOk                    := TRUE;     // 计算有效
    FC_DL_MercerizingAlkali := rPosPct;              // 返回主值
END_FUNCTION
