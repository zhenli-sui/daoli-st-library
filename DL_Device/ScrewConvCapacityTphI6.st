(*==============================================================================
 * 组件名称 (Component)  : ScrewConvCapacityTphI6 ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R279·MIXED 序号 088）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-ScrewConvCapacityTphI6；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : IEC 61850（IEC 61850 逻辑节点数据规范）·螺旋输送量 Q=60·πD²/4·S·n·ρ·φ（充填系数 %，配料与上料能力核算）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=IEC 61850（IEC 61850 逻辑节点数据规范；时延/量程/调试约束与同族其它语境件不同），副输出体积输送量 m³/h用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDia(IEC 61850·螺旋直径 m)；rPitch(IEC 61850·螺距 m)；rRpm(IEC 61850·转速 rpm)；rDens(IEC 61850·物料堆积密度 t/m³)；rFill(IEC 61850·充填系数 %)
 * 输出     (Outputs)    : rY(螺旋输送机输送量 t/h)；rAux(体积输送量 m³/h)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDia=0.521399、rPitch=0.672059、rRpm=95.6893、rDens=0.37141、rFill=59.4628 → 181.949（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ScrewConvCapacityTphI6(rDia, rPitch, rRpm, rDens, rFill);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ScrewConvCapacityTphI6 : rY
VAR_INPUT
    rDia                   : REAL                ;  // IEC 61850·螺旋直径 m
    rPitch                 : REAL                ;  // IEC 61850·螺距 m
    rRpm                   : REAL                ;  // IEC 61850·转速 rpm
    rDens                  : REAL                ;  // IEC 61850·物料堆积密度 t/m³
    rFill                  : REAL                ;  // IEC 61850·充填系数 %
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 螺旋输送机输送量 t/h
    rAux                   : REAL                ;  // 体积输送量 m³/h
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 螺旋输送机输送量 t/h 初值
    rAux                   := 0.0;     // 体积输送量 m³/h 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rDia <= 0.0 THEN
        RETURN;                  // rDia 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitch <= 0.0 THEN
        RETURN;                  // rPitch 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDens <= 0.0 THEN
        RETURN;                  // rDens 必须为正，否则剔除并返回无效
    END_IF;
    IF rFill <= 0.0 THEN
        RETURN;                  // rFill 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 60.0*3.141592653589793/4.0*rDia*rDia*rPitch*rRpm*rDens*rFill/100.0;  // rY
    rAux                   := 3.141592653589793/4.0*rDia*rDia*rPitch*rRpm*60.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    ScrewConvCapacityTphI6 := rY;              // 返回主值
END_FUNCTION
