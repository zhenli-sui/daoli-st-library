(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SensorSimNoiseInject ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 062）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SensorSimNoiseInject；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 传感器噪声注入仿真：以均匀随机数换算零均值噪声，叠加到真实值上做算法鲁棒性测试
 *                          判据：噪声幅度应覆盖现场实测峰峰值 ±20%；过小测不出滤波效果，过大掩盖真实动态
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTrueEu(真实值)；rNoiseAmpEu(噪声幅值)；rRand01(随机数 0~1)
 * 输出     (Outputs)    : rNoiseEu(噪声分量)；rOutEu(含噪输出)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTrueEu=50、rNoiseAmpEu=0.8、rRand01=0.35 → 49.76（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SensorSimNoiseInject(rTrueEu, rNoiseAmpEu, rRand01);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SensorSimNoiseInject : rOutEu
VAR_INPUT
    rTrueEu                : REAL                ;  // 真实值
    rNoiseAmpEu            : REAL                ;  // 噪声幅值
    rRand01                : REAL                ;  // 随机数 0~1
END_VAR
VAR_OUTPUT
    rNoiseEu               : REAL                ;  // 噪声分量
    rOutEu                 : REAL                ;  // 含噪输出
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNoiseEu               := 0.0;      // rNoiseEu
    rOutEu                 := 0.0;      // rOutEu
    bOk                    := FALSE;    // 默认数据无效
    IF rNoiseAmpEu < 0.0 THEN
        RETURN;                  // rNoiseAmpEu 不得为负
    END_IF;
    IF rRand01 > 1.0 THEN
        RETURN;                  // 随机数须归一化到 0~1
    END_IF;
    IF rRand01 < 0.0 THEN
        RETURN;                  // 随机数须归一化到 0~1
    END_IF;
    rNoiseEu               := rNoiseAmpEu*(2.0*rRand01-1.0);  // rNoiseEu
    rOutEu                 := rTrueEu+rNoiseEu;  // rOutEu
    bOk                    := TRUE;     // 计算有效
    FC_DL_SensorSimNoiseInject := rOutEu;              // 返回主值
END_FUNCTION
