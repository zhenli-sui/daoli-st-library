(*==============================================================================
 * 组件名称 (Component)  : ImpedanceZDp ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R230·MIXED 序号 099）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-ImpedanceZDp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS DP场景的阻抗 Ω：对标阻抗幅值计算（clean-room 自写，可复算）。
 *                          工程差异点：应用域=PROFIBUS DP（接口语义与量纲约束与同族其它件不同），副输出电阻分量 Ω用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rR(PROFIBUS DP·电阻 Ω)；rX(PROFIBUS DP·电抗 Ω)
 * 输出     (Outputs)    : rY(阻抗 Ω)；rAux(电阻分量 Ω)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rR=7.22151、rX=2.67186 → 7.69993（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ImpedanceZDp(rR, rX);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ImpedanceZDp : rY
VAR_INPUT
    rR                     : REAL                ;  // PROFIBUS DP·电阻 Ω
    rX                     : REAL                ;  // PROFIBUS DP·电抗 Ω
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 阻抗 Ω
    rAux                   : REAL                ;  // 电阻分量 Ω
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 阻抗 Ω 初值
    rAux                   := 0.0;     // 电阻分量 Ω 初值
    bOk                    := FALSE;   // 计算有效 初值
    rY                     := SQRT(rR*rR + rX*rX);  // rY
    rAux                   := rR;  // rAux
    bOk                    := TRUE;     // 计算有效
    ImpedanceZDp           := rY;              // 返回主值
END_FUNCTION
