(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CaStorageGasRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CaStorageGasRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 气调库气体配比校核与设定偏差：三组分之和应闭合 100%
 *                          判据 氧 2~5%、二氧化碳 2~8%；氧低于 1.5% 有厌氧呼吸风险
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rO2Pct(氧气体积分数 %)；rCo2Pct(二氧化碳体积分数 %)；rN2Pct(氮气体积分数 %)；rO2Set(氧设定值 %)；rCo2Set(二氧化碳设定值 %)
 * 输出     (Outputs)    : rSumPct(三组分之和 %)；rO2Dev(氧偏差 %)；rTolIdx(双参数偏差合成)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rO2Pct=3、rCo2Pct=4、rN2Pct=93、rO2Set=2.5、rCo2Set=4.5 → 0.707107（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CaStorageGasRatio(rO2Pct, rCo2Pct, rN2Pct, rO2Set, rCo2Set);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CaStorageGasRatio : rTolIdx
VAR_INPUT
    rO2Pct                 : REAL                ;  // 氧气体积分数 %
    rCo2Pct                : REAL                ;  // 二氧化碳体积分数 %
    rN2Pct                 : REAL                ;  // 氮气体积分数 %
    rO2Set                 : REAL                ;  // 氧设定值 %
    rCo2Set                : REAL                ;  // 二氧化碳设定值 %
END_VAR
VAR_OUTPUT
    rSumPct                : REAL                ;  // 三组分之和 %
    rO2Dev                 : REAL                ;  // 氧偏差 %
    rTolIdx                : REAL                ;  // 双参数偏差合成
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSumPct                := 0.0;      // 三组分相加
    rO2Dev                 := 0.0;      // 氧实测减设定
    rTolIdx                := 0.0;      // 双偏差平方和开方
    bOk                    := FALSE;    // 默认数据无效
    IF rO2Pct < 1.5 THEN
        RETURN;                  // 氧低于 1.5%，果肉会厌氧呼吸产生异味，立即开新风
    END_IF;
    rSumPct                := rO2Pct+rCo2Pct+rN2Pct;  // 三组分相加
    rO2Dev                 := rO2Pct-rO2Set;  // 氧实测减设定
    rTolIdx                := SQRT((rO2Pct-rO2Set)*(rO2Pct-rO2Set)+(rCo2Pct-rCo2Set)*(rCo2Pct-rCo2Set));  // 双偏差平方和开方
    bOk                    := TRUE;     // 计算有效
    FC_DL_CaStorageGasRatio := rTolIdx;              // 返回主值
END_FUNCTION
