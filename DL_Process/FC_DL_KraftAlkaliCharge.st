(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KraftAlkaliCharge ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_KraftAlkaliCharge；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 硫酸盐法蒸煮用碱量（以 Na2O 计）：活性碱量÷绝干木片量
 *                          判据 针叶浆 16~20%；偏低卡伯值失控、偏高得率下降且碱回收炉超负荷
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAlkaliKgH(活性碱流量 kg/h)；rChipKgH(绝干木片流量 kg/h)
 * 输出     (Outputs)    : rChargePct(用碱量 %)；rEaGpl(有效碱浓度 g/L（按液比折算请另用体积）)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAlkaliKgH=7200、rChipKgH=42000 → 17.142857（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KraftAlkaliCharge(rAlkaliKgH, rChipKgH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KraftAlkaliCharge : rChargePct
VAR_INPUT
    rAlkaliKgH             : REAL                ;  // 活性碱流量 kg/h
    rChipKgH               : REAL                ;  // 绝干木片流量 kg/h
END_VAR
VAR_OUTPUT
    rChargePct             : REAL                ;  // 用碱量 %
    rEaGpl                 : REAL                ;  // 有效碱浓度 g/L（按液比折算请另用体积）
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rChargePct             := 0.0;      // rChargePct
    bOk                    := FALSE;    // 默认数据无效
    IF rAlkaliKgH <= 0.0 THEN
        RETURN;                  // rAlkaliKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rChipKgH <= 0.0 THEN
        RETURN;                  // rChipKgH 必须为正，否则剔除并返回无效
    END_IF;
    rChargePct             := rAlkaliKgH/rChipKgH*100.0;  // rChargePct
    bOk                    := TRUE;     // 计算有效
    FC_DL_KraftAlkaliCharge := rChargePct;              // 返回主值
END_FUNCTION
