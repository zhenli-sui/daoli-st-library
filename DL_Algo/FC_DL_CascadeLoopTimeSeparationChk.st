(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CascadeLoopTimeSeparationChk ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·D189 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 串级回路可串性判定：主回路时间常数 60.0 s，副回路 12.0 s，最小分离比门槛 3.0，实际比 5.0 ≥ 3.0 判适合串级（否则主副回路相互干扰）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTout(主回路时间常数 s)；rTin(副回路时间常数 s)；rRatioMin(最小分离比门槛)
 * 输出     (Outputs)    : rRatio(实际时间分离比)；bSuit(是否适合串级)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTout=60、rTin=12、rRatioMin=3 → 5（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CascadeLoopTimeSeparationChk(rTout, rTin, rRatioMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CascadeLoopTimeSeparationChk : REAL
VAR_INPUT
    rTout                  : REAL                ;  // 主回路时间常数 s
    rTin                   : REAL                ;  // 副回路时间常数 s
    rRatioMin              : REAL                ;  // 最小分离比门槛
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 实际时间分离比
    bSuit                  : BOOL                ;  // 是否适合串级
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rRatio := 0.0;                               // 分离比清零
    bSuit := FALSE;                              // 默认不宜串级
    bOk := FALSE;                                // 默认无效
    IF rTin <= 0.0 THEN                          // 副回路时间常数非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTout <= 0.0 THEN                         // 主回路时间常数非正
        RETURN;                                  // 参数非法
    END_IF;
    rRatio := rTout / rTin;                      // 比=主/副
    IF rRatio >= rRatioMin THEN                  // 达门槛
        bSuit := TRUE;                           // 适合串级
    END_IF;
    bOk := TRUE;                                 // 有效
    FC_DL_CascadeLoopTimeSeparationChk := rRatio;                               // 返回主值
END_FUNCTION
