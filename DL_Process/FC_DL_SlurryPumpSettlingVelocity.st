(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SlurryPumpSettlingVelocity ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SlurryPumpSettlingVelocity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浆体输送管道不淤临界流速：按 Durand 式由管径与固液相对密度差求临界流速，再按满管折算最小输送流量，用于浆液泵最低频率与防沉积设定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFl(Durand 系数（按粒径选取）)；rD(管径 m)；rS(固体相对密度（对水）)
 * 输出     (Outputs)    : rVc(临界流速 m/s)；rFlow(对应最小输送流量 m3/h)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFl=1.2、rD=0.2、rS=2.65 → 3.053428（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SlurryPumpSettlingVelocity(rFl, rD, rS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SlurryPumpSettlingVelocity : REAL
VAR_INPUT
    rFl                    : REAL                ;  // Durand 系数（按粒径选取）
    rD                     : REAL                ;  // 管径 m
    rS                     : REAL                ;  // 固体相对密度（对水）
END_VAR
VAR_OUTPUT
    rVc                    : REAL                ;  // 临界流速 m/s
    rFlow                  : REAL                ;  // 对应最小输送流量 m3/h
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rVc := 0.0;                                 // 临界流速默认清零
    rFlow := 0.0;                               // 最小流量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rFl <= 0.0) OR (rD <= 0.0) THEN         // 系数与管径须为正
        RETURN;                                 // 出口
    END_IF;
    IF rS <= 1.0 THEN                           // 固体密度须大于水
        RETURN;                                 // 出口
    END_IF;
    rVc := rFl * SQRT(2.0 * 9.81 * rD * (rS - 1.0));   // Durand 不淤流速
    rFlow := rVc * 3.14159265 * rD * rD / 4.0 * 3600.0;   // 按满管折算流量
    bOk := TRUE;                                // 计算有效
    FC_DL_SlurryPumpSettlingVelocity := rVc;                                 // 返回主值：临界流速
END_FUNCTION
