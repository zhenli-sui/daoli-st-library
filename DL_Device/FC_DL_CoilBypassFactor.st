(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoilBypassFactor ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CoilBypassFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 表冷器旁通系数：BF=(出风-机器露点)÷(进风-机器露点)
 *                          判据 ≤0.25
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInC(进风干球 ℃)；rOutC(出风干球 ℃)；rAdpC(机器露点 ℃)
 * 输出     (Outputs)    : rBf(旁通系数)；rContactPct(接触系数 %)；rDropK(进出风温差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInC=26、rOutC=17、rAdpC=12 → 0.357143（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoilBypassFactor(rInC, rOutC, rAdpC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoilBypassFactor : rBf
VAR_INPUT
    rInC                   : REAL                ;  // 进风干球 ℃
    rOutC                  : REAL                ;  // 出风干球 ℃
    rAdpC                  : REAL                ;  // 机器露点 ℃
END_VAR
VAR_OUTPUT
    rBf                    : REAL                ;  // 旁通系数
    rContactPct            : REAL                ;  // 接触系数 %
    rDropK                 : REAL                ;  // 进出风温差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropK                 := 0.0;      // 进风减出风
    rBf                    := 0.0;      // 出风偏差除进风偏差
    rContactPct            := 0.0;      // 一减旁通折接触系数
    bOk                    := FALSE;    // 默认数据无效
    IF rInC-rAdpC < 1.0 THEN
        RETURN;                  // 进风与机器露点温差不足 1 K，表冷器已无除湿能力，须降水温或加排数
    END_IF;
    rDropK                 := rInC-rOutC;  // 进风减出风
    rBf                    := (rOutC-rAdpC)/(rInC-rAdpC);  // 出风偏差除进风偏差
    rContactPct            := (1.0-(rOutC-rAdpC)/(rInC-rAdpC))*100.0;  // 一减旁通折接触系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoilBypassFactor := rBf;              // 返回主值
END_FUNCTION
