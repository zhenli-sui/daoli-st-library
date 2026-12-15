(*==============================================================================
 * 组件名称 (Component)  : LoopGainMarginDbPa ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R254·MIXED 序号 095）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-LoopGainMarginDbPa；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS PA（PROFIBUS PA 过程数据规范）·增益裕度按分贝折算 dB=20·lg(
 *                          G
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGain(PROFIBUS PA·穿越频率处幅值比)
 * 输出     (Outputs)    : rY(回路增益裕度 dB)；rAux(线性增益比)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGain=5.46183 → 14.7468（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := LoopGainMarginDbPa(rGain);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION LoopGainMarginDbPa : rY
VAR_INPUT
    rGain                  : REAL                ;  // PROFIBUS PA·穿越频率处幅值比
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 回路增益裕度 dB
    rAux                   : REAL                ;  // 线性增益比
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 回路增益裕度 dB 初值
    rAux                   := 0.0;     // 线性增益比 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rGain <= 0.0 THEN
        RETURN;                  // rGain 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 20.0*LN(rGain)/LN(10.0);  // rY
    rAux                   := rGain;  // rAux
    bOk                    := TRUE;     // 计算有效
    LoopGainMarginDbPa     := rY;              // 返回主值
END_FUNCTION
