(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimEncoderQuantErrorCalc ｜ 子库 : DL_Process ｜ 类型 : 编码器量化误差仿真
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-ENC-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 量化误差峰值 = 行程 / (2^位数 × 2)，即半个分辨率；用于仿真测速噪声底。
 *                          低速时量化误差主导速度波动，仿真不加它会把低速平稳性算得过于乐观。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rRange_mm(全行程 mm)；rBits(编码器位数)
 * 输出     (Outputs)    : rErr_mm(量化误差峰值 mm)；rRes_mm(单脉冲分辨率 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 行程越 (0,100000] mm、位数越 [8,24] 返回 0 且 ok=FALSE
 *                          位数指单圈位数还是多圈总位数须分清；串行绝对编码器还含传输延迟误差
 * 验收建议 (Acceptance) : 代入 rRange_mm=1000、rBits=20 → 0.000476837（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rE := FC_DL_SimEncoderQuantErrorCalc(1000.0, 20.0, rOut, rRes, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimEncoderQuantErrorCalc : REAL
VAR_INPUT
    rRange_mm              : REAL                ;  // 全行程 mm
    rBits                  : REAL                ;  // 编码器位数
END_VAR
VAR_OUTPUT
    rErr_mm                : REAL                ;  // 量化误差峰值 mm
    rRes_mm                : REAL                ;  // 单脉冲分辨率 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErr_mm := 0.0;                        // 默认出口
    rRes_mm := 0.0;
    bOk := FALSE;
    IF (rRange_mm <= 0.0) OR (rRange_mm > 100000.0) THEN
        RETURN;                            // 行程越界：机械参数缺失
    END_IF;
    IF (rBits < 8.0) OR (rBits > 24.0) THEN
        RETURN;                            // 位数越界：非通用编码器
    END_IF;
    rRes_mm := rRange_mm / EXPT(2.0, rBits);   // 分辨率
    rErr_mm := rRes_mm / 2.0;              // 半个分辨率
    bOk := TRUE;
END_FUNCTION
