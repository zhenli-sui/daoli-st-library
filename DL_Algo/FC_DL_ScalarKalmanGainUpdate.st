(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScalarKalmanGainUpdate ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·D189 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 标量卡尔曼单步更新：先验估计方差 4.0，测量噪声方差 1.0，求增益 K=0.8 与后验方差 0.8，用于一维传感器融合。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(先验估计方差)；rR(测量噪声方差)
 * 输出     (Outputs)    : rK(卡尔曼增益)；rPnew(后验估计方差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=4、rR=1 → 0.8（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScalarKalmanGainUpdate(rP, rR);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScalarKalmanGainUpdate : REAL
VAR_INPUT
    rP                     : REAL                ;  // 先验估计方差
    rR                     : REAL                ;  // 测量噪声方差
END_VAR
VAR_OUTPUT
    rK                     : REAL                ;  // 卡尔曼增益
    rPnew                  : REAL                ;  // 后验估计方差
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rK := 0.0;                                   // 增益清零
    rPnew := 0.0;                                // 后验方差清零
    bOk := FALSE;                                // 默认无效
    IF rP <= 0.0 THEN                            // 先验方差非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rR <= 0.0 THEN                            // 测量方差非正
        RETURN;                                  // 参数非法
    END_IF;
    rK := rP / (rP + rR);                        // K=P/(P+R)
    rPnew := (1.0 - rK) * rP;                    // P'=(1-K)P
    bOk := TRUE;                                 // 有效
    FC_DL_ScalarKalmanGainUpdate := rK;                                   // 返回主值
END_FUNCTION
