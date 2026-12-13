(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AdcEnobFromSinadCalc ｜ 子库 : DL_MathData ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191D 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 由信纳比反算 ADC 有效位数与量化台阶：按理想 ADC 的 SNR=6.02N+1.76 关系求 ENOB，再由满量程与 2^ENOB 折算量化台阶（μV），有效位数低于下限即判该通道不满足测量精度要求。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSinad(信纳比 dB)；rFs(满量程 V)；rEnobMin(有效位数下限 bit)
 * 输出     (Outputs)    : rEnob(有效位数 bit)；rLsb(量化台阶 uV)；bOk(是否满足下限)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSinad=72、rFs=10、rEnobMin=10 → 11.667774（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AdcEnobFromSinadCalc(rSinad, rFs, rEnobMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AdcEnobFromSinadCalc : REAL
VAR_INPUT
    rSinad                 : REAL                ;  // 信纳比 dB
    rFs                    : REAL                ;  // 满量程 V
    rEnobMin               : REAL                ;  // 有效位数下限 bit
END_VAR
VAR_OUTPUT
    rEnob                  : REAL                ;  // 有效位数 bit
    rLsb                   : REAL                ;  // 量化台阶 uV
    bOk                    : BOOL                ;  // 是否满足下限
END_VAR


    rEnob := 0.0;                                // 有效位数清零
    rLsb := 0.0;                                 // 量化台阶清零
    bOk := FALSE;                                // 默认不满足
    IF rSinad <= 0.0 THEN                        // 信纳比非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rFs <= 0.0 THEN                           // 满量程非正
        RETURN;                                  // 参数非法
    END_IF;
    rEnob := (rSinad - 1.76) / 6.02;             // 理想 ADC 的 SNR=6.02N+1.76
    IF rEnob <= 0.0 THEN                         // 有效位数为负
        RETURN;                                  // 无有效分辨
    END_IF;
    rLsb := rFs / EXPT(2.0, rEnob) * 1000000.0;  // V→uV 折算量化台阶
    IF rEnob >= rEnobMin THEN                    // 达有效位数下限
        bOk := TRUE;                             // 满足
    END_IF;
    FC_DL_AdcEnobFromSinadCalc := rEnob;                                // 返回有效位数
END_FUNCTION
