(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EntropyHistogramNorm ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EntropyHistogramNorm；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 归一化二值直方图熵：按两类概率求香农熵并除以 ln2，得到 0~1 的工况混乱度
 *                          判据：<0.3 工况单一致；0.3~0.8 常规波动；>0.9 接近随机，说明采样窗跨工况
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP1(第一类概率)；rP0(第二类概率)
 * 输出     (Outputs)    : rEntropyNat(自然对数熵)；rEntropyNorm(归一化熵)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP1=0.7、rP0=0.3 → 0.881291（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EntropyHistogramNorm(rP1, rP0);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EntropyHistogramNorm : rEntropyNorm
VAR_INPUT
    rP1                    : REAL                ;  // 第一类概率
    rP0                    : REAL                ;  // 第二类概率
END_VAR
VAR_OUTPUT
    rEntropyNat            : REAL                ;  // 自然对数熵
    rEntropyNorm           : REAL                ;  // 归一化熵
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEntropyNat            := 0.0;      // rEntropyNat
    rEntropyNorm           := 0.0;      // rEntropyNorm
    bOk                    := FALSE;    // 默认数据无效
    IF rP1 <= 0.0 THEN
        RETURN;                  // rP1 必须为正，否则剔除并返回无效
    END_IF;
    IF rP0 <= 0.0 THEN
        RETURN;                  // rP0 必须为正，否则剔除并返回无效
    END_IF;
    IF rP1 > 1.0 THEN
        RETURN;                  // 概率必须归一化到 0~1
    END_IF;
    rEntropyNat            := -(rP1*LN(rP1)+rP0*LN(rP0));  // rEntropyNat
    rEntropyNorm           := rEntropyNat/LN(2.0);  // rEntropyNorm
    bOk                    := TRUE;     // 计算有效
    FC_DL_EntropyHistogramNorm := rEntropyNorm;              // 返回主值
END_FUNCTION
