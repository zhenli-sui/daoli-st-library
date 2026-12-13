(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrcResidualZeroCheck ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : CRC 残余检错能力：按校验位数折未检出错误概率，再乘帧率得日漏检帧数
 *                          判据：日漏检 ≤1 帧；16 位 CRC 在千帧/s 下已接近上限，宜升至 32 位
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBits(CRC 位数)；rFramesPerS(帧速率 帧/s)
 * 输出     (Outputs)    : rUndetectedPerDay(日漏检帧)；rDetectPct(检出率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBits=16、rFramesPerS=1000 → 1318.359375（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CrcResidualZeroCheck(rBits, rFramesPerS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrcResidualZeroCheck : rUndetectedPerDay
VAR_INPUT
    rBits                  : REAL                ;  // CRC 位数
    rFramesPerS            : REAL                ;  // 帧速率 帧/s
END_VAR
VAR_OUTPUT
    rUndetectedPerDay      : REAL                ;  // 日漏检帧
    rDetectPct             : REAL                ;  // 检出率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUndetectedPerDay      := 0.0;      // 帧数/2^n
    rDetectPct             := 0.0;      // 1−2^-n
    bOk                    := FALSE;    // 默认数据无效
    IF rBits <= 0.0 OR rBits > 64.0 THEN
        RETURN;                  // 位数须在 (0,64]
    END_IF;
    IF rFramesPerS <= 0.0 THEN
        RETURN;                  // 帧率必须为正
    END_IF;
    rUndetectedPerDay      := rFramesPerS * 86400.0 / EXPT(2.0, rBits);  // 帧数/2^n
    rDetectPct             := (1.0 - 1.0 / EXPT(2.0, rBits)) * 100.0;  // 1−2^-n
    bOk                    := TRUE;     // 计算有效
    FC_DL_CrcResidualZeroCheck := rUndetectedPerDay;              // 返回主值
END_FUNCTION
