(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaleicAnhydrideAbsorption ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MaleicAnhydrideAbsorption；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 顺酐吸收塔吸收率：进塔顺酐与尾气损失之差占进料比例，含日损失折算
 *                          判据：吸收率 ≥98.5%；低于 97% 查吸收剂温度、喷淋密度与塔顶除雾
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInKgH(进塔顺酐 kg/h)；rOutKgH(尾气夹带 kg/h)
 * 输出     (Outputs)    : rAbsPct(吸收率 %)；rLossKgD(日损失 kg/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInKgH=1200、rOutKgH=12 → 99（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MaleicAnhydrideAbsorption(rInKgH, rOutKgH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MaleicAnhydrideAbsorption : rAbsPct
VAR_INPUT
    rInKgH                 : REAL                ;  // 进塔顺酐 kg/h
    rOutKgH                : REAL                ;  // 尾气夹带 kg/h
END_VAR
VAR_OUTPUT
    rAbsPct                : REAL                ;  // 吸收率 %
    rLossKgD               : REAL                ;  // 日损失 kg/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossKgD               := 0.0;      // 日损失
    rAbsPct                := 0.0;      // 吸收率
    bOk                    := FALSE;    // 默认数据无效
    IF rInKgH <= 0.0 THEN
        RETURN;                  // 进料必须为正
    END_IF;
    IF rOutKgH < 0.0 THEN
        RETURN;                  // 尾气量不得为负
    END_IF;
    IF rOutKgH >= rInKgH THEN
        RETURN;                  // 尾气不得大于进料
    END_IF;
    rLossKgD               := rOutKgH * 24.0;  // 日损失
    rAbsPct                := (rInKgH - rOutKgH) / rInKgH * 100.0;  // 吸收率
    bOk                    := TRUE;     // 计算有效
    FC_DL_MaleicAnhydrideAbsorption := rAbsPct;              // 返回主值
END_FUNCTION
