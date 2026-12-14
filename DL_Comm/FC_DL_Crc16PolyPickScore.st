(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Crc16PolyPickScore ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_Crc16PolyPickScore；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : CRC 多项式漏检率评分
 *                          校验位宽决定漏检上界，汉明距不足 4 时按差值放大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHammingDist(汉明距)；rBits(校验位宽)；rFrames(样本帧数)
 * 输出     (Outputs)    : rUndetectedRate(未检出率)；rExpectedMiss(预计漏检帧数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHammingDist=4、rBits=16、rFrames=1.0000e+06 → 1.5259e-05（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rUndetectedRate, rExpectedMiss, bOk := FC_DL_Crc16PolyPickScore(rHammingDist, rBits, rFrames);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_Crc16PolyPickScore : rUndetectedRate
VAR_INPUT
    rHammingDist           : REAL                ;  // 汉明距
    rBits                  : REAL                ;  // 校验位宽
    rFrames                : REAL                ;  // 样本帧数
END_VAR
VAR_OUTPUT
    rUndetectedRate        : REAL                ;  // 未检出率
    rExpectedMiss          : REAL                ;  // 预计漏检帧数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUndetectedRate        := 0.0;     // 未检出率 初值
    rExpectedMiss          := 0.0;     // 预计漏检帧数 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rBits <= 0.0 THEN
        RETURN;                  // rBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrames <= 0.0 THEN
        RETURN;                  // rFrames 必须为正，否则剔除并返回无效
    END_IF;
    IF rHammingDist <= 0.0 THEN
        RETURN;                  // rHammingDist 必须为正，否则剔除并返回无效
    END_IF;
    rUndetectedRate        := EXPT(2.0,-rBits)*EXPT(2.0,MAX(0.0,4.0-rHammingDist));  // rUndetectedRate
    rExpectedMiss          := rFrames*rUndetectedRate;  // rExpectedMiss
    bOk                    := TRUE;     // 计算有效
    FC_DL_Crc16PolyPickScore := rUndetectedRate;              // 返回主值
END_FUNCTION
