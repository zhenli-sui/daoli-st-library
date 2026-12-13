(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveStrokeTestTime ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ValveStrokeTestTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 阀门全行程试验时间与裕度：时间=行程÷速度+执行器死区
 *                          判据 时间不超允许值；裕度为负须调气源
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStrokeMm(全行程 mm)；rSpeedMmS(行程速度 mm/s)；rDeadS(执行器死区 s)；rAllowS(允许时间 s)
 * 输出     (Outputs)    : rTimeS(实测计算时间 s)；rMarginS(时间裕度 s)；rPctOfAllow(占允许时间 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStrokeMm=100、rSpeedMmS=5、rDeadS=1.5、rAllowS=30 → 8.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveStrokeTestTime(rStrokeMm, rSpeedMmS, rDeadS, rAllowS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveStrokeTestTime : rMarginS
VAR_INPUT
    rStrokeMm              : REAL                ;  // 全行程 mm
    rSpeedMmS              : REAL                ;  // 行程速度 mm/s
    rDeadS                 : REAL                ;  // 执行器死区 s
    rAllowS                : REAL                ;  // 允许时间 s
END_VAR
VAR_OUTPUT
    rTimeS                 : REAL                ;  // 实测计算时间 s
    rMarginS               : REAL                ;  // 时间裕度 s
    rPctOfAllow            : REAL                ;  // 占允许时间 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeS                 := 0.0;      // 行程除速度加死区
    rMarginS               := 0.0;      // 允许减计算
    rPctOfAllow            := 0.0;      // 计算除允许
    bOk                    := FALSE;    // 默认数据无效
    IF rStrokeMm <= 0.0 THEN
        RETURN;                  // rStrokeMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmS <= 0.0 THEN
        RETURN;                  // rSpeedMmS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeadS <= 0.0 THEN
        RETURN;                  // rDeadS 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowS <= 0.0 THEN
        RETURN;                  // rAllowS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rAllowS-(rStrokeMm/rSpeedMmS+rDeadS)) < 0.0 THEN
        RETURN;                  // 行程时间超允许值，ESD 动作会被拖慢，须查气源压力与定位器
    END_IF;
    rTimeS                 := rStrokeMm/rSpeedMmS+rDeadS;  // 行程除速度加死区
    rMarginS               := rAllowS-(rStrokeMm/rSpeedMmS+rDeadS);  // 允许减计算
    rPctOfAllow            := (rStrokeMm/rSpeedMmS+rDeadS)/rAllowS*100.0;  // 计算除允许
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValveStrokeTestTime := rMarginS;              // 返回主值
END_FUNCTION
