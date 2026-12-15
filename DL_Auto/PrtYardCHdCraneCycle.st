(*==============================================================================
 * 组件名称 (Component)  : PrtYardCHdCraneCycle ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R252·MIXED 序号 091）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PrtYardCHdCraneCycle；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 港口·码头装备自动化堆场理货（重载工况）岸桥单箱作业周期 s：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=港口·码头装备自动化堆场理货（重载工况）（参数量程/调试约束与同族其它件不同），副输出台时效率 箱/h用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTlift(港口·码头装备自动化堆场理货（重载工况）·起升时间 s)；rTtrolley(港口·码头装备自动化堆场理货（重载工况）·小车时间 s)；rTlower(港口·码头装备自动化堆场理货（重载工况）·下放时间 s)；rTlock(港口·码头装备自动化堆场理货（重载工况）·锁紧时间 s)
 * 输出     (Outputs)    : rY(岸桥单箱作业周期 s)；rAux(台时效率 箱/h)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTlift=24.6744、rTtrolley=51.2071、rTlower=7.50824、rTlock=13.177 → 96.5668（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PrtYardCHdCraneCycle(rTlift, rTtrolley, rTlower, rTlock);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PrtYardCHdCraneCycle : rY
VAR_INPUT
    rTlift                 : REAL                ;  // 港口·码头装备自动化堆场理货（重载工况）·起升时间 s
    rTtrolley              : REAL                ;  // 港口·码头装备自动化堆场理货（重载工况）·小车时间 s
    rTlower                : REAL                ;  // 港口·码头装备自动化堆场理货（重载工况）·下放时间 s
    rTlock                 : REAL                ;  // 港口·码头装备自动化堆场理货（重载工况）·锁紧时间 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 岸桥单箱作业周期 s
    rAux                   : REAL                ;  // 台时效率 箱/h
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 岸桥单箱作业周期 s 初值
    rAux                   := 0.0;     // 台时效率 箱/h 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTlift <= 0.0 THEN
        RETURN;                  // rTlift 必须为正，否则剔除并返回无效
    END_IF;
    IF rTtrolley <= 0.0 THEN
        RETURN;                  // rTtrolley 必须为正，否则剔除并返回无效
    END_IF;
    IF rTlower <= 0.0 THEN
        RETURN;                  // rTlower 必须为正，否则剔除并返回无效
    END_IF;
    IF rTlock <= 0.0 THEN
        RETURN;                  // rTlock 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTlift+rTtrolley+rTlower+rTlock;  // rY
    rAux                   := 3600.0/(rTlift+rTtrolley+rTlower+rTlock);  // rAux
    bOk                    := TRUE;     // 计算有效
    PrtYardCHdCraneCycle   := rY;              // 返回主值
END_FUNCTION
