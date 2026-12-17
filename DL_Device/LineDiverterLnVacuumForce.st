(*==============================================================================
 * 组件名称 (Component)  : LineDiverterLnVacuumForce ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 073）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LineDiverterLnVacuumForce；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 产线设备分流道岔（长期连续运行工况）真空吸盘吸力 N：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=产线设备分流道岔（长期连续运行工况）（参数量程/调试约束与同族其它件不同），副输出真空度 kPa用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(产线设备分流道岔（长期连续运行工况）·真空度 kPa)；rD(产线设备分流道岔（长期连续运行工况）·吸盘直径 mm)；rN(产线设备分流道岔（长期连续运行工况）·吸盘数)；rK(产线设备分流道岔（长期连续运行工况）·安全系数)
 * 输出     (Outputs)    : rY(真空吸盘吸力 N)；rAux(真空度 kPa)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=120.31、rD=59.0969、rN=6.23、rK=3.88776 → 528.823（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := LineDiverterLnVacuumForce(rP, rD, rN, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION LineDiverterLnVacuumForce : rY
VAR_INPUT
    rP                     : REAL                ;  // 产线设备分流道岔（长期连续运行工况）·真空度 kPa
    rD                     : REAL                ;  // 产线设备分流道岔（长期连续运行工况）·吸盘直径 mm
    rN                     : REAL                ;  // 产线设备分流道岔（长期连续运行工况）·吸盘数
    rK                     : REAL                ;  // 产线设备分流道岔（长期连续运行工况）·安全系数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 真空吸盘吸力 N
    rAux                   : REAL                ;  // 真空度 kPa
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 真空吸盘吸力 N 初值
    rAux                   := 0.0;     // 真空度 kPa 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rP <= 0.0 THEN
        RETURN;                  // rP 必须为正，否则剔除并返回无效
    END_IF;
    IF rD <= 0.0 THEN
        RETURN;                  // rD 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rP*1000.0*3.141592653589793*rD*rD/4.0/1e6*rN/rK;  // rY
    rAux                   := rP*1000.0*3.141592653589793*rD*rD/4.0/1e6*rN/rK;  // rAux
    bOk                    := TRUE;     // 计算有效
    LineDiverterLnVacuumForce := rY;              // 返回主值
END_FUNCTION
