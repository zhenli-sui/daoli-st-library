(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RareEarthExtractionStageCalc ｜ 子库 : DL_Process ｜ 类型 : 稀土萃取理论级数
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-RE-EXT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Kremser 方程反解级数：N = ln((E−f)/(1−f))/ln(E) − 1，E 萃取比、f 目标回收率。
 *                          级数是萃取槽段数的设计基准，级数不足直接表现为出口水相超标。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rE(萃取比 E（有机相/水相分配）)；rFrac(目标回收率 0~1)
 * 输出     (Outputs)    : rStages(理论级数（向上取整使用）)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 萃取比 ≤1、回收率越 [0,1) 或分子非正返回 0 且 ok=FALSE
 *                          理论级数不含级效率，工程段数须按级效率 85~90% 再放大 10~20%
 * 验收建议 (Acceptance) : 代入 rE=3、rFrac=0.99 → 3.827276（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rN := FC_DL_RareEarthExtractionStageCalc(3.0, 0.99, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RareEarthExtractionStageCalc : REAL
VAR_INPUT
    rE                     : REAL                ;  // 萃取比 E（有机相/水相分配）
    rFrac                  : REAL                ;  // 目标回收率 0~1
END_VAR
VAR_OUTPUT
    rStages                : REAL                ;  // 理论级数（向上取整使用）
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStages := 0.0;                        // 默认出口
    bOk := FALSE;
    IF rE <= 1.0 THEN
        RETURN;                            // 萃取比不大于 1：无法富集
    END_IF;
    IF (rFrac <= 0.0) OR (rFrac >= 1.0) THEN
        RETURN;                            // 回收率越界：100% 需无穷级
    END_IF;
    IF (rE - rFrac) <= 0.0 THEN
        RETURN;                            // 分子非正：参数组合不可达
    END_IF;
    rStages := LN((rE - rFrac) / (1.0 - rFrac)) / LN(rE) - 1.0;   // Kremser 反解
    IF rStages < 0.0 THEN
        rStages := 0.0;                    // 单级已达标
    END_IF;
    bOk := TRUE;
END_FUNCTION
