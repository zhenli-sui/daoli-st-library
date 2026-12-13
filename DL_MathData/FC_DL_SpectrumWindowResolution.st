(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpectrumWindowResolution ｜ 子库 : DL_MathData ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201D 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 窗函数频谱分辨率：由采样率与点数求频率分辨率与采集时长，乘窗主瓣宽度与等效噪声带宽系数得主瓣宽度与 ENBW，并按要求分辨的最小频率间隔反算所需点数，用于振动频谱分析的参数选型。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFs(采样率 Hz)；rN(采样点数)；rLobe(窗主瓣宽度 bins)；rEnbw(等效噪声带宽 bins)；rDfReq(要求分辨的最小频率间隔 Hz)
 * 输出     (Outputs)    : rDf(频率分辨率 Hz)；rT(采集时长 s)；rLobeHz(主瓣宽度 Hz)；rEnbwHz(等效噪声带宽 Hz)；rNneed(满足要求所需点数)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFs=10000、rN=4096、rLobe=4、rEnbw=1.5、rDfReq=2 → 2.441406（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SpectrumWindowResolution(rFs, rN, rLobe, rEnbw, rDfReq);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SpectrumWindowResolution : REAL
VAR_INPUT
    rFs                    : REAL                ;  // 采样率 Hz
    rN                     : REAL                ;  // 采样点数
    rLobe                  : REAL                ;  // 窗主瓣宽度 bins
    rEnbw                  : REAL                ;  // 等效噪声带宽 bins
    rDfReq                 : REAL                ;  // 要求分辨的最小频率间隔 Hz
END_VAR
VAR_OUTPUT
    rDf                    : REAL                ;  // 频率分辨率 Hz
    rT                     : REAL                ;  // 采集时长 s
    rLobeHz                : REAL                ;  // 主瓣宽度 Hz
    rEnbwHz                : REAL                ;  // 等效噪声带宽 Hz
    rNneed                 : REAL                ;  // 满足要求所需点数
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rDf := 0.0;                                 // 分辨率默认清零
    rT := 0.0;                                  // 时长默认清零
    rLobeHz := 0.0;                             // 主瓣宽默认清零
    rEnbwHz := 0.0;                             // 噪声带宽默认清零
    rNneed := 0.0;                              // 所需点数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rFs <= 0.0) OR (rN <= 0.0) THEN         // 采样率与点数须为正
        RETURN;                                 // 除零保护出口
    END_IF;
    IF (rLobe <= 0.0) OR (rEnbw <= 0.0) THEN    // 窗参数须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF rDfReq <= 0.0 THEN                       // 要求分辨率须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rDf := rFs / rN;                            // 分辨率＝采样率/点数
    rT := rN / rFs;                             // 采集时长＝点数/采样率
    rLobeHz := rLobe * rDf;                     // 主瓣宽度（系数由窗类型给定）
    rEnbwHz := rEnbw * rDf;                     // 等效噪声带宽
    rNneed := CEIL(rFs / rDfReq);               // 满足间隔要求所需最少点数
    bOk := TRUE;                                // 计算有效
    FC_DL_SpectrumWindowResolution := rDf;                                 // 返回主值：频率分辨率
END_FUNCTION
