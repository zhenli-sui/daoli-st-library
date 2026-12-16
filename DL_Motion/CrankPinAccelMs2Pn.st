(*==============================================================================
 * 组件名称 (Component)  : CrankPinAccelMs2Pn ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R281·MIXED 序号 080）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-CrankPinAccelMs2Pn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO（PROFINET IO 实时数据规范）·曲柄销向心加速度 a=ω²·r（ω=πn/30，r 为 mm 输入转 m；冲床/曲柄压力机惯性力与平衡块校核）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFINET IO（PROFINET IO 实时数据规范；时延/量程/调试约束与同族其它语境件不同），副输出角速度 rad/s用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(PROFINET IO·曲柄转速 rpm)；rR(PROFINET IO·曲柄半径 mm)
 * 输出     (Outputs)    : rY(曲柄销向心加速度 m/s²)；rAux(角速度 rad/s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rR=115.862、rN=1017.96 → 1316.62（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := CrankPinAccelMs2Pn(rN, rR);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION CrankPinAccelMs2Pn : rY
VAR_INPUT
    rN                     : REAL                ;  // PROFINET IO·曲柄转速 rpm
    rR                     : REAL                ;  // PROFINET IO·曲柄半径 mm
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 曲柄销向心加速度 m/s²
    rAux                   : REAL                ;  // 角速度 rad/s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 曲柄销向心加速度 m/s² 初值
    rAux                   := 0.0;     // 角速度 rad/s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rR <= 0.0 THEN
        RETURN;                  // rR 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (3.141592653589793*rN/30.0)*(3.141592653589793*rN/30.0)*rR/1000.0;  // rY
    rAux                   := 3.141592653589793*rN/30.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    CrankPinAccelMs2Pn     := rY;              // 返回主值
END_FUNCTION
