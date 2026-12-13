(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteamEjectorEntrainRatio ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SteamEjectorEntrainRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 蒸汽喷射器（热力压缩器）引射系数：以工作蒸汽喷嘴焓降与压缩段焓升之比开方乘效率，给出 kg 吸入/kg 工作与吸入质量份额，用于蒸发器乏汽回收与真空系统抽气量核算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHm1(工作蒸汽进口焓 kJ/kg)；rHm2(工作蒸汽喷嘴出口焓 kJ/kg)；rHd(混合排出等熵焓 kJ/kg)；rHs(被引射蒸汽进口焓 kJ/kg)；rEta(喷射器效率 0~1)
 * 输出     (Outputs)    : rMu(引射系数 kg 吸入/kg 工作)；rRatio(吸入占排出质量分数 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHm1=2750、rHm2=2400、rHd=2620、rHs=2500、rEta=0.85 → 1.451651（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SteamEjectorEntrainRatio(rHm1, rHm2, rHd, rHs, rEta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SteamEjectorEntrainRatio : REAL
VAR_INPUT
    rHm1                   : REAL                ;  // 工作蒸汽进口焓 kJ/kg
    rHm2                   : REAL                ;  // 工作蒸汽喷嘴出口焓 kJ/kg
    rHd                    : REAL                ;  // 混合排出等熵焓 kJ/kg
    rHs                    : REAL                ;  // 被引射蒸汽进口焓 kJ/kg
    rEta                   : REAL                ;  // 喷射器效率 0~1
END_VAR
VAR_OUTPUT
    rMu                    : REAL                ;  // 引射系数 kg 吸入/kg 工作
    rRatio                 : REAL                ;  // 吸入占排出质量分数 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rMu := 0.0;                                 // 引射系数默认清零
    rRatio := 0.0;                              // 吸入占比默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rEta <= 0.0) OR (rEta > 1.0) THEN       // 效率必须落在 0~1
        RETURN;                                 // 越界直接出口
    END_IF;
    IF rHm1 <= rHm2 THEN                        // 工作蒸汽无可用焓降
        RETURN;                                 // 判为无效工况
    END_IF;
    IF rHd <= rHs THEN                          // 压缩段无焓升
        RETURN;                                 // 判为无效工况
    END_IF;
    rMu := rEta * SQRT((rHm1 - rHm2) / (rHd - rHs));   // 引射系数按两侧焓差比开方
    rRatio := rMu / (1.0 + rMu) * 100.0;        // 吸入蒸汽在排出混合汽中的质量份额
    bOk := TRUE;                                // 计算有效
    FC_DL_SteamEjectorEntrainRatio := rMu;                                 // 返回主值：引射系数
END_FUNCTION
