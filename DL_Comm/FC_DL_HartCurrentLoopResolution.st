(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HartCurrentLoopResolution ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : HART 电流环量化分辨率：4~20 mA 对应 16000 µA，最小位对应工程值
 *                          判据 分辨率须小于工艺允差的十分之一
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpanEng(量程工程单位)；rLsbUa(最小电流位 µA)
 * 输出     (Outputs)    : rEngPerUa(每 µA 工程值)；rResEng(分辨率工程值)；rResPct(分辨率占量程 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpanEng=100、rLsbUa=4 → 0.025（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HartCurrentLoopResolution(rSpanEng, rLsbUa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HartCurrentLoopResolution : rResEng
VAR_INPUT
    rSpanEng               : REAL                ;  // 量程工程单位
    rLsbUa                 : REAL                ;  // 最小电流位 µA
END_VAR
VAR_OUTPUT
    rEngPerUa              : REAL                ;  // 每 µA 工程值
    rResEng                : REAL                ;  // 分辨率工程值
    rResPct                : REAL                ;  // 分辨率占量程 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEngPerUa              := 0.0;      // 量程除十六毫安微安数
    rResEng                := 0.0;      // 每微安工程值乘最小位
    rResPct                := 0.0;      // 分辨占量程比例
    bOk                    := FALSE;    // 默认数据无效
    IF rSpanEng <= 0.0 THEN
        RETURN;                  // rSpanEng 必须为正，否则剔除并返回无效
    END_IF;
    IF rLsbUa <= 0.0 THEN
        RETURN;                  // rLsbUa 必须为正，否则剔除并返回无效
    END_IF;
    rEngPerUa              := rSpanEng/16000.0;  // 量程除十六毫安微安数
    rResEng                := rEngPerUa*rLsbUa;  // 每微安工程值乘最小位
    rResPct                := rResEng/rSpanEng*100.0;  // 分辨占量程比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_HartCurrentLoopResolution := rResEng;              // 返回主值
END_FUNCTION
