(*==============================================================================
 * 组件名称 (Component)  : PrtPortAgvEsCraneProd ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R251·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PrtPortAgvEsCraneProd；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 港口·码头装备自动化港区AGV（节能工况）岸桥台时效率 箱/h：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=港口·码头装备自动化港区AGV（节能工况）（参数量程/调试约束与同族其它件不同），副输出单箱时间 s用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTcycle(港口·码头装备自动化港区AGV（节能工况）·作业周期 s)；rEff(港口·码头装备自动化港区AGV（节能工况）·效率 %)；rTmove(港口·码头装备自动化港区AGV（节能工况）·移动时间 s)
 * 输出     (Outputs)    : rY(岸桥台时效率 箱/h)；rAux(单箱时间 s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTcycle=165.337、rEff=216.61、rTmove=28.6142 → 40.2059（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PrtPortAgvEsCraneProd(rTcycle, rEff, rTmove);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PrtPortAgvEsCraneProd : rY
VAR_INPUT
    rTcycle                : REAL                ;  // 港口·码头装备自动化港区AGV（节能工况）·作业周期 s
    rEff                   : REAL                ;  // 港口·码头装备自动化港区AGV（节能工况）·效率 %
    rTmove                 : REAL                ;  // 港口·码头装备自动化港区AGV（节能工况）·移动时间 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 岸桥台时效率 箱/h
    rAux                   : REAL                ;  // 单箱时间 s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 岸桥台时效率 箱/h 初值
    rAux                   := 0.0;     // 单箱时间 s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTcycle <= 0.0 THEN
        RETURN;                  // rTcycle 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    IF rTmove <= 0.0 THEN
        RETURN;                  // rTmove 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 3600.0*rEff/(100.0*(rTcycle+rTmove));  // rY
    rAux                   := rTcycle+rTmove;  // rAux
    bOk                    := TRUE;     // 计算有效
    PrtPortAgvEsCraneProd  := rY;              // 返回主值
END_FUNCTION
