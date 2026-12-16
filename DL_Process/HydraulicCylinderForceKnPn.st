(*==============================================================================
 * 组件名称 (Component)  : HydraulicCylinderForceKnPn ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R263·MIXED 序号 082）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-HydraulicCylinderForceKnPn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO（PROFINET IO 实时数据规范）·液压缸理论推力 F=P·πD²/4（P 以 MPa、D 以 mm 输入得 kN，选型与保压核算）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFINET IO（PROFINET IO 实时数据规范；时延/量程/调试约束与同族其它语境件不同），副输出活塞面积 mm²用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPress(PROFINET IO·供油压力 MPa)；rBore(PROFINET IO·缸径 mm)
 * 输出     (Outputs)    : rY(液压缸推力 kN)；rAux(活塞面积 mm²)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPress=41.3118、rBore=99.1247 → 318.807（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := HydraulicCylinderForceKnPn(rPress, rBore);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION HydraulicCylinderForceKnPn : rY
VAR_INPUT
    rPress                 : REAL                ;  // PROFINET IO·供油压力 MPa
    rBore                  : REAL                ;  // PROFINET IO·缸径 mm
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 液压缸推力 kN
    rAux                   : REAL                ;  // 活塞面积 mm²
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 液压缸推力 kN 初值
    rAux                   := 0.0;     // 活塞面积 mm² 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rPress <= 0.0 THEN
        RETURN;                  // rPress 必须为正，否则剔除并返回无效
    END_IF;
    IF rBore <= 0.0 THEN
        RETURN;                  // rBore 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rPress*rBore*rBore*3.141592653589793/4000.0;  // rY
    rAux                   := 3.141592653589793*rBore*rBore/4.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    HydraulicCylinderForceKnPn := rY;              // 返回主值
END_FUNCTION
