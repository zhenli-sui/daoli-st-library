(*==============================================================================
 * 组件名称 (Component)  : VfdVfdMEsBrakeEnergy ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R256·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-VfdVfdMEsBrakeEnergy；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 变频器控制机床主轴变频器（节能工况）制动能量 kJ：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=变频器控制机床主轴变频器（节能工况）（参数量程/调试约束与同族其它件不同），副输出转速平方差 rpm2用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJ(变频器控制机床主轴变频器（节能工况）·转动惯量 kgm2)；rN1(变频器控制机床主轴变频器（节能工况）·初始转速 rpm)；rN2(变频器控制机床主轴变频器（节能工况）·终了转速 rpm)；rK(变频器控制机床主轴变频器（节能工况）·制动裕度)
 * 输出     (Outputs)    : rY(制动能量 kJ)；rAux(转速平方差 rpm2)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJ=3.44417、rN1=1078.88、rN2=374.813、rK=0.489708 → 9465.07（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := VfdVfdMEsBrakeEnergy(rJ, rN1, rN2, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION VfdVfdMEsBrakeEnergy : rY
VAR_INPUT
    rJ                     : REAL                ;  // 变频器控制机床主轴变频器（节能工况）·转动惯量 kgm2
    rN1                    : REAL                ;  // 变频器控制机床主轴变频器（节能工况）·初始转速 rpm
    rN2                    : REAL                ;  // 变频器控制机床主轴变频器（节能工况）·终了转速 rpm
    rK                     : REAL                ;  // 变频器控制机床主轴变频器（节能工况）·制动裕度
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 制动能量 kJ
    rAux                   : REAL                ;  // 转速平方差 rpm2
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 制动能量 kJ 初值
    rAux                   := 0.0;     // 转速平方差 rpm2 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rJ <= 0.0 THEN
        RETURN;                  // rJ 必须为正，否则剔除并返回无效
    END_IF;
    IF rN1 <= 0.0 THEN
        RETURN;                  // rN1 必须为正，否则剔除并返回无效
    END_IF;
    IF rN2 <= 0.0 THEN
        RETURN;                  // rN2 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 0.005483*rK*rJ*ABS(rN1*rN1-rN2*rN2);  // rY
    rAux                   := ABS(rN1*rN1-rN2*rN2);  // rAux
    bOk                    := TRUE;     // 计算有效
    VfdVfdMEsBrakeEnergy   := rY;              // 返回主值
END_FUNCTION
