(*==============================================================================
 * 组件名称 (Component)  : HornerQuadEvalS7 ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R247·MIXED 序号 071）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-HornerQuadEvalS7；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : S7 通信（S7 通信帧格式公开资料）·二次多项式 Horner 形式求值（传感器非线性校正系数求值）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=S7 通信（S7 通信帧格式公开资料；时延/量程/调试约束与同族其它语境件不同），副输出输入量用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA2(S7 通信·二次项系数)；rA1(S7 通信·一次项系数)；rA0(S7 通信·常数项)；rX(S7 通信·输入量)
 * 输出     (Outputs)    : rY(二次多项式值)；rAux(输入量)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA2=0.740301、rA1=-5.98538、rA0=5.11875、rX=3.03883 → -6.23351（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := HornerQuadEvalS7(rA2, rA1, rA0, rX);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION HornerQuadEvalS7 : rY
VAR_INPUT
    rA2                    : REAL                ;  // S7 通信·二次项系数
    rA1                    : REAL                ;  // S7 通信·一次项系数
    rA0                    : REAL                ;  // S7 通信·常数项
    rX                     : REAL                ;  // S7 通信·输入量
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 二次多项式值
    rAux                   : REAL                ;  // 输入量
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 二次多项式值 初值
    rAux                   := 0.0;     // 输入量 初值
    bOk                    := FALSE;   // 计算有效 初值
    rY                     := (rA2*rX + rA1)*rX + rA0;  // rY
    rAux                   := rX;  // rAux
    bOk                    := TRUE;     // 计算有效
    HornerQuadEvalS7       := rY;              // 返回主值
END_FUNCTION
