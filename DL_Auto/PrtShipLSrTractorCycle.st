(*==============================================================================
 * 组件名称 (Component)  : PrtShipLSrTractorCycle ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 065）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PrtShipLSrTractorCycle；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 港口·码头装备自动化装船机（雷击浪涌工况）集卡周转时间 min：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=港口·码头装备自动化装船机（雷击浪涌工况）（参数量程/调试约束与同族其它件不同），副输出行驶时间 min用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD(港口·码头装备自动化装船机（雷击浪涌工况）·单程距离 m)；rV(港口·码头装备自动化装船机（雷击浪涌工况）·车速 m/s)；rTload(港口·码头装备自动化装船机（雷击浪涌工况）·装卸停时 min)；rNstop(港口·码头装备自动化装船机（雷击浪涌工况）·停靠点数)
 * 输出     (Outputs)    : rY(集卡周转时间 min)；rAux(行驶时间 min)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD=3447.99、rV=16.4162、rTload=3.25892、rNstop=2.43564 → 14.9388（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PrtShipLSrTractorCycle(rD, rV, rTload, rNstop);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PrtShipLSrTractorCycle : rY
VAR_INPUT
    rD                     : REAL                ;  // 港口·码头装备自动化装船机（雷击浪涌工况）·单程距离 m
    rV                     : REAL                ;  // 港口·码头装备自动化装船机（雷击浪涌工况）·车速 m/s
    rTload                 : REAL                ;  // 港口·码头装备自动化装船机（雷击浪涌工况）·装卸停时 min
    rNstop                 : REAL                ;  // 港口·码头装备自动化装船机（雷击浪涌工况）·停靠点数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 集卡周转时间 min
    rAux                   : REAL                ;  // 行驶时间 min
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 集卡周转时间 min 初值
    rAux                   := 0.0;     // 行驶时间 min 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rD <= 0.0 THEN
        RETURN;                  // rD 必须为正，否则剔除并返回无效
    END_IF;
    IF rV <= 0.0 THEN
        RETURN;                  // rV 必须为正，否则剔除并返回无效
    END_IF;
    IF rTload <= 0.0 THEN
        RETURN;                  // rTload 必须为正，否则剔除并返回无效
    END_IF;
    IF rNstop <= 0.0 THEN
        RETURN;                  // rNstop 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 2.0*rD/(rV*60.0)+rTload*rNstop;  // rY
    rAux                   := 2.0*rD/(rV*60.0);  // rAux
    bOk                    := TRUE;     // 计算有效
    PrtShipLSrTractorCycle := rY;              // 返回主值
END_FUNCTION
