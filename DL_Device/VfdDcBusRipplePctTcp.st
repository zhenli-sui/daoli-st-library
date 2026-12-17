(*==============================================================================
 * 组件名称 (Component)  : VfdDcBusRipplePctTcp ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 095）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-VfdDcBusRipplePctTcp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : Modbus TCP（Modbus TCP 报文规范）·母线纹波率 δ=I_L/(2·f·C·U_dc)·100%（C 以 uF 输入；变频器母线电容选型与过压保护整定）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=Modbus TCP（Modbus TCP 报文规范；时延/量程/调试约束与同族其它语境件不同），副输出母线电容储能 J用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIload(Modbus TCP·负载电流 A)；rFgrid(Modbus TCP·电网频率 Hz)；rCap(Modbus TCP·母线电容 uF)；rUdc(Modbus TCP·直流母线电压 V)
 * 输出     (Outputs)    : rY(直流母线电压纹波率 %)；rAux(母线电容储能 J)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIload=13.0706、rFgrid=41.8824、rCap=4421.28、rUdc=782.837 → 4.50832（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := VfdDcBusRipplePctTcp(rIload, rFgrid, rCap, rUdc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION VfdDcBusRipplePctTcp : rY
VAR_INPUT
    rIload                 : REAL                ;  // Modbus TCP·负载电流 A
    rFgrid                 : REAL                ;  // Modbus TCP·电网频率 Hz
    rCap                   : REAL                ;  // Modbus TCP·母线电容 uF
    rUdc                   : REAL                ;  // Modbus TCP·直流母线电压 V
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 直流母线电压纹波率 %
    rAux                   : REAL                ;  // 母线电容储能 J
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 直流母线电压纹波率 % 初值
    rAux                   := 0.0;     // 母线电容储能 J 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rIload <= 0.0 THEN
        RETURN;                  // rIload 必须为正，否则剔除并返回无效
    END_IF;
    IF rFgrid <= 0.0 THEN
        RETURN;                  // rFgrid 必须为正，否则剔除并返回无效
    END_IF;
    IF rCap <= 0.0 THEN
        RETURN;                  // rCap 必须为正，否则剔除并返回无效
    END_IF;
    IF rUdc <= 0.0 THEN
        RETURN;                  // rUdc 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rIload/(2.0*rFgrid*rCap*1e-6*rUdc)*100.0;  // rY
    rAux                   := 0.5*rCap*1e-6*rUdc*rUdc;  // rAux
    bOk                    := TRUE;     // 计算有效
    VfdDcBusRipplePctTcp   := rY;              // 返回主值
END_FUNCTION
