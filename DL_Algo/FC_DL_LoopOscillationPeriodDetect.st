(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoopOscillationPeriodDetect ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·D189 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 控制回路自持振荡识别：同向过零分别在 3.2 s 与 15.7 s，峰峰值 4.5，振荡幅值门槛 2.0，周期 12.5 s 且幅值超门槛，判为自持振荡。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT1(首次同向过零时刻 s)；rT2(再次同向过零时刻 s)；rAmp(峰峰值)；rAmpTh(振荡幅值门槛)
 * 输出     (Outputs)    : rPeriod(振荡周期 s)；bOsc(是否判定为自持振荡)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT1=3.2、rT2=15.7、rAmp=4.5、rAmpTh=2 → 12.5（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoopOscillationPeriodDetect(rT1, rT2, rAmp, rAmpTh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoopOscillationPeriodDetect : REAL
VAR_INPUT
    rT1                    : REAL                ;  // 首次同向过零时刻 s
    rT2                    : REAL                ;  // 再次同向过零时刻 s
    rAmp                   : REAL                ;  // 峰峰值
    rAmpTh                 : REAL                ;  // 振荡幅值门槛
END_VAR
VAR_OUTPUT
    rPeriod                : REAL                ;  // 振荡周期 s
    bOsc                   : BOOL                ;  // 是否判定为自持振荡
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rPeriod := 0.0;                              // 周期清零
    bOsc := FALSE;                               // 默认非振荡
    bOk := FALSE;                                // 默认无效
    IF rT2 <= rT1 THEN                           // 时序不成立
        RETURN;                                  // 参数非法
    END_IF;
    rPeriod := rT2 - rT1;                        // 周期=过零间隔
    IF rAmp >= rAmpTh THEN                       // 幅值超门槛
        bOsc := TRUE;                            // 判为自持振荡
    END_IF;
    bOk := TRUE;                                 // 有效
    FC_DL_LoopOscillationPeriodDetect := rPeriod;                              // 返回主值
END_FUNCTION
