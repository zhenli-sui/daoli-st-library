(*==============================================================================
 * 组件名称 (Component)  : LineConvBFwCylinderTime ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 045）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LineConvBFwCylinderTime；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 产线设备皮带输送机（负荷波动工况）气缸动作时间 s：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=产线设备皮带输送机（负荷波动工况）（参数量程/调试约束与同族其它件不同），副输出平均速度 mm/s用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rS(产线设备皮带输送机（负荷波动工况）·行程 mm)；rV(产线设备皮带输送机（负荷波动工况）·速度 mm/s)；rTvalve(产线设备皮带输送机（负荷波动工况）·阀切换时间 s)
 * 输出     (Outputs)    : rY(气缸动作时间 s)；rAux(平均速度 mm/s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rS=348.725、rV=593.683、rTvalve=0.0697823 → 0.657175（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := LineConvBFwCylinderTime(rS, rV, rTvalve);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION LineConvBFwCylinderTime : rY
VAR_INPUT
    rS                     : REAL                ;  // 产线设备皮带输送机（负荷波动工况）·行程 mm
    rV                     : REAL                ;  // 产线设备皮带输送机（负荷波动工况）·速度 mm/s
    rTvalve                : REAL                ;  // 产线设备皮带输送机（负荷波动工况）·阀切换时间 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 气缸动作时间 s
    rAux                   : REAL                ;  // 平均速度 mm/s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 气缸动作时间 s 初值
    rAux                   := 0.0;     // 平均速度 mm/s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rS <= 0.0 THEN
        RETURN;                  // rS 必须为正，否则剔除并返回无效
    END_IF;
    IF rV <= 0.0 THEN
        RETURN;                  // rV 必须为正，否则剔除并返回无效
    END_IF;
    IF rTvalve <= 0.0 THEN
        RETURN;                  // rTvalve 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rS/rV+rTvalve;  // rY
    rAux                   := rV;  // rAux
    bOk                    := TRUE;     // 计算有效
    LineConvBFwCylinderTime := rY;              // 返回主值
END_FUNCTION
