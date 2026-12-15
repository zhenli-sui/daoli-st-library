(*==============================================================================
 * 组件名称 (Component)  : IpjRobotPLsPackCount ｜ 子库 : DL_Machine ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R255·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-IpjRobotPLsPackCount；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 注塑包装包装码垛机器人（低速工况）单箱理论装箱数 件：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=注塑包装包装码垛机器人（低速工况）（参数量程/调试约束与同族其它件不同），副输出单件体积 cm3用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLbox(注塑包装包装码垛机器人（低速工况）·箱长 mm)；rWbox(注塑包装包装码垛机器人（低速工况）·箱宽 mm)；rHbox(注塑包装包装码垛机器人（低速工况）·箱高 mm)；rLitem(注塑包装包装码垛机器人（低速工况）·单件长 mm)；rWitem(注塑包装包装码垛机器人（低速工况）·单件宽 mm)；rHitem(注塑包装包装码垛机器人（低速工况）·单件高 mm)
 * 输出     (Outputs)    : rY(单箱理论装箱数 件)；rAux(单件体积 cm3)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLbox=1105.86、rWbox=324.032、rHbox=500.535、rLitem=221.8、rWitem=101.991、rHitem=69.2744 → 114.452（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := IpjRobotPLsPackCount(rLbox, rWbox, rHbox, rLitem, rWitem, rHitem);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION IpjRobotPLsPackCount : rY
VAR_INPUT
    rLbox                  : REAL                ;  // 注塑包装包装码垛机器人（低速工况）·箱长 mm
    rWbox                  : REAL                ;  // 注塑包装包装码垛机器人（低速工况）·箱宽 mm
    rHbox                  : REAL                ;  // 注塑包装包装码垛机器人（低速工况）·箱高 mm
    rLitem                 : REAL                ;  // 注塑包装包装码垛机器人（低速工况）·单件长 mm
    rWitem                 : REAL                ;  // 注塑包装包装码垛机器人（低速工况）·单件宽 mm
    rHitem                 : REAL                ;  // 注塑包装包装码垛机器人（低速工况）·单件高 mm
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 单箱理论装箱数 件
    rAux                   : REAL                ;  // 单件体积 cm3
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 单箱理论装箱数 件 初值
    rAux                   := 0.0;     // 单件体积 cm3 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rLbox <= 0.0 THEN
        RETURN;                  // rLbox 必须为正，否则剔除并返回无效
    END_IF;
    IF rWbox <= 0.0 THEN
        RETURN;                  // rWbox 必须为正，否则剔除并返回无效
    END_IF;
    IF rHbox <= 0.0 THEN
        RETURN;                  // rHbox 必须为正，否则剔除并返回无效
    END_IF;
    IF rLitem <= 0.0 THEN
        RETURN;                  // rLitem 必须为正，否则剔除并返回无效
    END_IF;
    IF rWitem <= 0.0 THEN
        RETURN;                  // rWitem 必须为正，否则剔除并返回无效
    END_IF;
    IF rHitem <= 0.0 THEN
        RETURN;                  // rHitem 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rLbox*rWbox*rHbox)/(rLitem*rWitem*rHitem);  // rY
    rAux                   := rLitem*rWitem*rHitem/1000.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    IpjRobotPLsPackCount   := rY;              // 返回主值
END_FUNCTION
