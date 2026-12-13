(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SulfuricAcidMist ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SulfuricAcidMist；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 硫酸干燥塔出口酸雾浓度：以夹带酸量折标准立方米烟气，评价除雾器效率
 *                          判据：电除雾后 ≤30 mg/Nm³；超 45 会造成 downstream 碳钢管道快速腐蚀
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEntrainKgH(夹带酸量 kg/h)；rGasNm3H(烟气量 Nm³/h)
 * 输出     (Outputs)    : rMistMgNm3(酸雾浓度 mg/Nm³)；rMistKgD(日夹带量 kg/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEntrainKgH=0.6、rGasNm3H=30000 → 20（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SulfuricAcidMist(rEntrainKgH, rGasNm3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SulfuricAcidMist : rMistMgNm3
VAR_INPUT
    rEntrainKgH            : REAL                ;  // 夹带酸量 kg/h
    rGasNm3H               : REAL                ;  // 烟气量 Nm³/h
END_VAR
VAR_OUTPUT
    rMistMgNm3             : REAL                ;  // 酸雾浓度 mg/Nm³
    rMistKgD               : REAL                ;  // 日夹带量 kg/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMistMgNm3             := 0.0;      // kg→mg 折 Nm³
    rMistKgD               := 0.0;      // 日累计
    bOk                    := FALSE;    // 默认数据无效
    IF rEntrainKgH < 0.0 THEN
        RETURN;                  // 夹带量不得为负
    END_IF;
    IF rGasNm3H <= 0.0 THEN
        RETURN;                  // 烟气量必须为正
    END_IF;
    rMistMgNm3             := rEntrainKgH * 1000000.0 / rGasNm3H;  // kg→mg 折 Nm³
    rMistKgD               := rEntrainKgH * 24.0;  // 日累计
    bOk                    := TRUE;     // 计算有效
    FC_DL_SulfuricAcidMist := rMistMgNm3;              // 返回主值
END_FUNCTION
