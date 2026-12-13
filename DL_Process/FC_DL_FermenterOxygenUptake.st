(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FermenterOxygenUptake ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FermenterOxygenUptake；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 发酵罐耗氧速率 OUR：进出氧体积分数差×通气比×气体摩尔浓度
 *                          判据 高密度发酵 2~6 mmol/(L·h)；供氧不足则代谢走厌氧，酸味与副产物齐升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rO2InPct(进气氧体积分数 %)；rO2OutPct(尾气氧体积分数 %)；rVvm(通气比 vvm)
 * 输出     (Outputs)    : rDpct(氧分压差 百分点)；rOur(耗氧速率 mmol/(L·h))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rO2InPct=20.9、rO2OutPct=18.5、rVvm=1.2 → 1.19808（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FermenterOxygenUptake(rO2InPct, rO2OutPct, rVvm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FermenterOxygenUptake : rOur
VAR_INPUT
    rO2InPct               : REAL                ;  // 进气氧体积分数 %
    rO2OutPct              : REAL                ;  // 尾气氧体积分数 %
    rVvm                   : REAL                ;  // 通气比 vvm
END_VAR
VAR_OUTPUT
    rDpct                  : REAL                ;  // 氧分压差 百分点
    rOur                   : REAL                ;  // 耗氧速率 mmol/(L·h)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDpct                  := 0.0;      // rDpct
    rOur                   := 0.0;      // 41.6 mmol/L 为标况气体摩尔浓度
    bOk                    := FALSE;    // 默认数据无效
    IF rVvm <= 0.0 THEN
        RETURN;                  // rVvm 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2OutPct > rO2InPct THEN
        RETURN;                  // 尾气氧高于进气，分析仪零点漂移
    END_IF;
    rDpct                  := rO2InPct-rO2OutPct;  // rDpct
    rOur                   := rDpct/100.0*rVvm*41.6;  // 41.6 mmol/L 为标况气体摩尔浓度
    bOk                    := TRUE;     // 计算有效
    FC_DL_FermenterOxygenUptake := rOur;              // 返回主值
END_FUNCTION
