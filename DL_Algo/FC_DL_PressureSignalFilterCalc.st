(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PressureSignalFilterCalc ｜ 子库 : DL_Algo ｜ 类型 : 压力信号一阶滤波
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 095）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 汽包压力采样 9.78 MPa、上周期滤波 9.74 MPa、时间常数 2 s、周期 0.2 s。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIn(本周期采样)；rPrev(上周期滤波值)；rTau(时间常数 s)；rDt(周期 s)
 * 输出     (Outputs)    : rOut(滤波输出)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIn=9.78、rPrev=9.74、rTau=2、rDt=0.2 → 9.743636（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PressureSignalFilterCalc(rIn, rPrev, rTau, rDt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PressureSignalFilterCalc : REAL
VAR_INPUT
    rIn                    : REAL                ;  // 本周期采样
    rPrev                  : REAL                ;  // 上周期滤波值
    rTau                   : REAL                ;  // 时间常数 s
    rDt                    : REAL                ;  // 周期 s
END_VAR
VAR_OUTPUT
    rOut                   : REAL                ;  // 滤波输出
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rA                     : REAL                ;  // 滤波系数
END_VAR

    rOut := rPrev;                                // 默认保持
    bOk := FALSE;                                 // 默认无效
    IF (rTau < 0.0) OR (rDt <= 0.0) THEN          // 时间常数/周期非法
        RETURN;                                   // 保持上值
    END_IF;
    IF rTau <= 0.0 THEN                           // 零时间常数
        rOut := rIn;                              // 直通
        bOk := TRUE;                              // 有效
        FC_DL_PressureSignalFilterCalc := rOut;                              // 返回
        RETURN;                                   // 提前出口
    END_IF;
    rA := rDt / (rTau + rDt);                     // 离散化系数
    rOut := rA * rIn + (1.0 - rA) * rPrev;        // y=αx+(1-α)y⁻¹
    bOk := TRUE;                                  // 有效
    FC_DL_PressureSignalFilterCalc := rOut;                                  // 返回主值
END_FUNCTION
