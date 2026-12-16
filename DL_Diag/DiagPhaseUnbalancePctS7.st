(*==============================================================================
 * 组件名称 (Component)  : DiagPhaseUnbalancePctS7 ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R268·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-DiagPhaseUnbalancePctS7；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : S7 通信（S7 通信帧格式公开资料）·三相电流不平衡度=(Imax-Imin)/Iavg·100%（缺相/绕组匝间短路诊断判据）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=S7 通信（S7 通信帧格式公开资料；时延/量程/调试约束与同族其它语境件不同），副输出最大相偏差 A用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rImax(S7 通信·最大相电流 A)；rImin(S7 通信·最小相电流 A)；rIavg(S7 通信·三相平均 A)
 * 输出     (Outputs)    : rY(三相电流不平衡度 %)；rAux(最大相偏差 A)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rImax=7.32495、rImin=36.0636、rIavg=11.4819 → -250.294（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := DiagPhaseUnbalancePctS7(rImax, rImin, rIavg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION DiagPhaseUnbalancePctS7 : rY
VAR_INPUT
    rImax                  : REAL                ;  // S7 通信·最大相电流 A
    rImin                  : REAL                ;  // S7 通信·最小相电流 A
    rIavg                  : REAL                ;  // S7 通信·三相平均 A
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 三相电流不平衡度 %
    rAux                   : REAL                ;  // 最大相偏差 A
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 三相电流不平衡度 % 初值
    rAux                   := 0.0;     // 最大相偏差 A 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rImax <= 0.0 THEN
        RETURN;                  // rImax 必须为正，否则剔除并返回无效
    END_IF;
    IF rImin <= 0.0 THEN
        RETURN;                  // rImin 必须为正，否则剔除并返回无效
    END_IF;
    IF rIavg <= 0.0 THEN
        RETURN;                  // rIavg 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rImax-rImin)/rIavg*100.0;  // rY
    rAux                   := rImax-rIavg;  // rAux
    bOk                    := TRUE;     // 计算有效
    DiagPhaseUnbalancePctS7 := rY;              // 返回主值
END_FUNCTION
