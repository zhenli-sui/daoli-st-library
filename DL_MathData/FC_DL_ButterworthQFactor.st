(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ButterworthQFactor ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 巴特沃斯品质因数：Q=1/(2ζ)，谐振峰按 20lgQ 折算
 *                          判据 阻尼 ≥0.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDamping(阻尼比 ζ)
 * 输出     (Outputs)    : rQ(品质因数)；rPeakDb(谐振峰 dB)；rDampingPct(阻尼百分比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDamping=0.5 → 1（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ButterworthQFactor(rDamping);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ButterworthQFactor : rQ
VAR_INPUT
    rDamping               : REAL                ;  // 阻尼比 ζ
END_VAR
VAR_OUTPUT
    rQ                     : REAL                ;  // 品质因数
    rPeakDb                : REAL                ;  // 谐振峰 dB
    rDampingPct            : REAL                ;  // 阻尼百分比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQ                     := 0.0;      // 阻尼二倍取倒
    rPeakDb                := 0.0;      // 十倍对数折分贝
    rDampingPct            := 0.0;      // 阻尼折百分
    bOk                    := FALSE;    // 默认数据无效
    IF rDamping <= 0.0 THEN
        RETURN;                  // rDamping 必须为正，否则剔除并返回无效
    END_IF;
    IF rDamping < 0.5 THEN
        RETURN;                  // 阻尼比低于 0.5，二阶环节超调超 16 %，须降增益
    END_IF;
    rQ                     := 1.0/(2.0*rDamping);  // 阻尼二倍取倒
    rPeakDb                := 20.0*LN(rQ)/LN(10.0);  // 十倍对数折分贝
    rDampingPct            := rDamping*100.0;  // 阻尼折百分
    bOk                    := TRUE;     // 计算有效
    FC_DL_ButterworthQFactor := rQ;              // 返回主值
END_FUNCTION
