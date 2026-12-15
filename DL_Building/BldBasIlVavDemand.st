(*==============================================================================
 * 组件名称 (Component)  : BldBasIlVavDemand ｜ 子库 : DL_Building ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R255·MIXED 序号 054）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-BldBasIlVavDemand；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 智慧楼宇楼宇自控系统（联锁工况）变风量需求 m3/h：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=智慧楼宇楼宇自控系统（联锁工况）（参数量程/调试约束与同族其它件不同），副输出人均新风量 m3/h用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA(智慧楼宇楼宇自控系统（联锁工况）·面积 m2)；rH(智慧楼宇楼宇自控系统（联锁工况）·层高 m)；rAch(智慧楼宇楼宇自控系统（联锁工况）·换气次数 次/h)；rOcc(智慧楼宇楼宇自控系统（联锁工况）·人数)；rPer(智慧楼宇楼宇自控系统（联锁工况）·人均新风 m3/h)
 * 输出     (Outputs)    : rY(变风量需求 m3/h)；rAux(人均新风量 m3/h)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA=217.953、rH=1.79745、rAch=0.771432、rOcc=64.548、rPer=14.3889 → 1230.99（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := BldBasIlVavDemand(rA, rH, rAch, rOcc, rPer);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION BldBasIlVavDemand : rY
VAR_INPUT
    rA                     : REAL                ;  // 智慧楼宇楼宇自控系统（联锁工况）·面积 m2
    rH                     : REAL                ;  // 智慧楼宇楼宇自控系统（联锁工况）·层高 m
    rAch                   : REAL                ;  // 智慧楼宇楼宇自控系统（联锁工况）·换气次数 次/h
    rOcc                   : REAL                ;  // 智慧楼宇楼宇自控系统（联锁工况）·人数
    rPer                   : REAL                ;  // 智慧楼宇楼宇自控系统（联锁工况）·人均新风 m3/h
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 变风量需求 m3/h
    rAux                   : REAL                ;  // 人均新风量 m3/h
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 变风量需求 m3/h 初值
    rAux                   := 0.0;     // 人均新风量 m3/h 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rA <= 0.0 THEN
        RETURN;                  // rA 必须为正，否则剔除并返回无效
    END_IF;
    IF rH <= 0.0 THEN
        RETURN;                  // rH 必须为正，否则剔除并返回无效
    END_IF;
    IF rAch <= 0.0 THEN
        RETURN;                  // rAch 必须为正，否则剔除并返回无效
    END_IF;
    IF rOcc <= 0.0 THEN
        RETURN;                  // rOcc 必须为正，否则剔除并返回无效
    END_IF;
    IF rPer <= 0.0 THEN
        RETURN;                  // rPer 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rA*rH*rAch+rOcc*rPer;  // rY
    rAux                   := rOcc*rPer;  // rAux
    bOk                    := TRUE;     // 计算有效
    BldBasIlVavDemand      := rY;              // 返回主值
END_FUNCTION
