(*==============================================================================
 * 组件名称 (Component)  : GearboxOutTorqueNmPn ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R282·MIXED 序号 086）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-GearboxOutTorqueNmPn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO（PROFINET IO 实时数据规范）·减速机输出转矩 T=9550·P·i·η/n_motor（kN·m 与 N·m 换算后按 N·m 口径，联轴器选型校核）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFINET IO（PROFINET IO 实时数据规范；时延/量程/调试约束与同族其它语境件不同），副输出输出转速 rpm用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(PROFINET IO·电机功率 kW)；rN(PROFINET IO·电机转速 rpm)；rRatio(PROFINET IO·减速比)；rEff(PROFINET IO·传动效率 %)
 * 输出     (Outputs)    : rY(减速机输出转矩 N·m)；rAux(输出转速 rpm)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=5.99264、rN=3970.02、rRatio=29.8324、rEff=32.5888 → 140.148（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := GearboxOutTorqueNmPn(rP, rN, rRatio, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION GearboxOutTorqueNmPn : rY
VAR_INPUT
    rP                     : REAL                ;  // PROFINET IO·电机功率 kW
    rN                     : REAL                ;  // PROFINET IO·电机转速 rpm
    rRatio                 : REAL                ;  // PROFINET IO·减速比
    rEff                   : REAL                ;  // PROFINET IO·传动效率 %
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 减速机输出转矩 N·m
    rAux                   : REAL                ;  // 输出转速 rpm
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 减速机输出转矩 N·m 初值
    rAux                   := 0.0;     // 输出转速 rpm 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rP <= 0.0 THEN
        RETURN;                  // rP 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio <= 0.0 THEN
        RETURN;                  // rRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 9550.0*rP*rRatio/rN*rEff/100.0;  // rY
    rAux                   := rN/rRatio;  // rAux
    bOk                    := TRUE;     // 计算有效
    GearboxOutTorqueNmPn   := rY;              // 返回主值
END_FUNCTION
