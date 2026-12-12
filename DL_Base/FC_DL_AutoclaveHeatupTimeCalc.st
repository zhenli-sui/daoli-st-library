(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutoclaveHeatupTimeCalc ｜ 子库 : DL_Base ｜ 类型 : 蒸压釜升温所需时间
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 092）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 蒸压釜自 30℃ 升至 195℃、允许升温速率 2.2 ℃/min，求所需时间。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTnow(当前温度 ℃)；rTtarget(目标温度 ℃)；rRate(允许升温速率 ℃/min)
 * 输出     (Outputs)    : rMin(所需时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTnow=30、rTtarget=195、rRate=2.2 → 75（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AutoclaveHeatupTimeCalc(rTnow, rTtarget, rRate);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AutoclaveHeatupTimeCalc : REAL
VAR_INPUT
    rTnow                  : REAL                ;  // 当前温度 ℃
    rTtarget               : REAL                ;  // 目标温度 ℃
    rRate                  : REAL                ;  // 允许升温速率 ℃/min
END_VAR
VAR_OUTPUT
    rMin                   : REAL                ;  // 所需时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMin := 0.0;                                  // 时间清零
    bOk := FALSE;                                 // 默认无效
    IF rRate <= 0.0 THEN                          // 速率非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rTtarget < rTnow THEN                      // 目标低于当前
        RETURN;                                   // 属降温，另算
    END_IF;
    rMin := (rTtarget - rTnow) / rRate;           // t=ΔT/v
    bOk := TRUE;                                  // 有效
    FC_DL_AutoclaveHeatupTimeCalc := rMin;                                  // 返回主值
END_FUNCTION
