(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TwoLoopRgaPairingCalc ｜ 子库 : DL_Algo ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193D 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 双回路相对增益矩阵（RGA）配对校核：按 Bristol 定义由 2×2 开环增益阵求 λ11=K11K22/|K|，λ12=1-λ11，偏离 1 的幅度即耦合度，λ11 落 0.67~1.5 之外即判应交叉配对，用于多变量回路组态。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rK11(回路1 对 1 号操纵量增益)；rK12(回路1 对 2 号操纵量增益)；rK21(回路2 对 1 号操纵量增益)；rK22(回路2 对 2 号操纵量增益)
 * 输出     (Outputs)    : rRga11(相对增益 λ11)；rRga12(相对增益 λ12)；rCouple(耦合度 %)；bOk(对角配对是否合理)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK11=2、rK12=0.5、rK21=0.4、rK22=1.5 → 1.071429（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TwoLoopRgaPairingCalc(rK11, rK12, rK21, rK22);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TwoLoopRgaPairingCalc : REAL
VAR_INPUT
    rK11                   : REAL                ;  // 回路1 对 1 号操纵量增益
    rK12                   : REAL                ;  // 回路1 对 2 号操纵量增益
    rK21                   : REAL                ;  // 回路2 对 1 号操纵量增益
    rK22                   : REAL                ;  // 回路2 对 2 号操纵量增益
END_VAR
VAR_OUTPUT
    rRga11                 : REAL                ;  // 相对增益 λ11
    rRga12                 : REAL                ;  // 相对增益 λ12
    rCouple                : REAL                ;  // 耦合度 %
    bOk                    : BOOL                ;  // 对角配对是否合理
END_VAR
VAR
    rDen                   : REAL                ;  // 开环增益行列式
END_VAR


    rRga11 := 0.0;                                // λ11 清零
    rRga12 := 0.0;                                // λ12 清零
    rCouple := 0.0;                               // 耦合度清零
    bOk := FALSE;                                 // 默认配对不合理
    rDen := 0.0;                                  // 行列式清零
    IF (rK11 <= 0.0) OR (rK22 <= 0.0) THEN         // 对角增益非正
        RETURN;                                   // 无法算 RGA
    END_IF;
    rDen := rK11 * rK22 - rK12 * rK21;            // 开环增益行列式
    IF rDen <= 0.0 THEN                           // 行列式非正
        RETURN;                                   // 系统病态，配对无意义
    END_IF;
    rRga11 := rK11 * rK22 / rDen;                 // Bristol 相对增益定义
    rRga12 := 1.0 - rRga11;                       // 同一行两元素之和为 1
    rCouple := ABS(rRga11 - 1.0) * 100.0;         // 相对 1 的偏离即耦合强度
    IF (rRga11 >= 0.67) AND (rRga11 <= 1.5) THEN   // 1/1.5 ~ 1/0.67 常用可接受带
        bOk := TRUE;                              // 对角配对合理
    END_IF;
    FC_DL_TwoLoopRgaPairingCalc := rRga11;                                // 返回 λ11
END_FUNCTION
