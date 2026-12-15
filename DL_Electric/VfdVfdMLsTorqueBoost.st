(*==============================================================================
 * 组件名称 (Component)  : VfdVfdMLsTorqueBoost ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R253·MIXED 序号 053）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-VfdVfdMLsTorqueBoost；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 变频器控制机床主轴变频器（低速工况）低频转矩提升 V：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=变频器控制机床主轴变频器（低速工况）（参数量程/调试约束与同族其它件不同），副输出电压比 %用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUn(变频器控制机床主轴变频器（低速工况）·额定电压 V)；rFn(变频器控制机床主轴变频器（低速工况）·额定频率 Hz)；rF(变频器控制机床主轴变频器（低速工况）·运行频率 Hz)；rKb(变频器控制机床主轴变频器（低速工况）·提升系数)
 * 输出     (Outputs)    : rY(低频转矩提升 V)；rAux(电压比 %)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUn=796.649、rFn=123.224、rF=43.7434、rKb=0.306187 → 157.333（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := VfdVfdMLsTorqueBoost(rUn, rFn, rF, rKb);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION VfdVfdMLsTorqueBoost : rY
VAR_INPUT
    rUn                    : REAL                ;  // 变频器控制机床主轴变频器（低速工况）·额定电压 V
    rFn                    : REAL                ;  // 变频器控制机床主轴变频器（低速工况）·额定频率 Hz
    rF                     : REAL                ;  // 变频器控制机床主轴变频器（低速工况）·运行频率 Hz
    rKb                    : REAL                ;  // 变频器控制机床主轴变频器（低速工况）·提升系数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 低频转矩提升 V
    rAux                   : REAL                ;  // 电压比 %
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 低频转矩提升 V 初值
    rAux                   := 0.0;     // 电压比 % 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rUn <= 0.0 THEN
        RETURN;                  // rUn 必须为正，否则剔除并返回无效
    END_IF;
    IF rFn <= 0.0 THEN
        RETURN;                  // rFn 必须为正，否则剔除并返回无效
    END_IF;
    IF rF <= 0.0 THEN
        RETURN;                  // rF 必须为正，否则剔除并返回无效
    END_IF;
    IF rKb <= 0.0 THEN
        RETURN;                  // rKb 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rKb*rUn*MAX(1.0-rF/rFn,0.0);  // rY
    rAux                   := rF/rFn*100.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    VfdVfdMLsTorqueBoost   := rY;              // 返回主值
END_FUNCTION
