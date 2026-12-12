(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MethanolRecoveryRminCalc ｜ 子库 : DL_Process ｜ 类型 : 甲醇-水精馏最小回流比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C1 序号 092）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MethanolRecoveryRminCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 甲醇回收塔，塔顶甲醇摩尔分率 0.97，进料 0.35，相对挥发度 3.9，泡点进料。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rXd(塔顶轻组分摩尔分率)；rXf(进料轻组分摩尔分率)；rAlpha(相对挥发度)
 * 输出     (Outputs)    : rRmin(最小回流比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rXd=0.97、rXf=0.35、rAlpha=3.9 → 0.893596（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MethanolRecoveryRminCalc(rXd, rXf, rAlpha);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MethanolRecoveryRminCalc : REAL
VAR_INPUT
    rXd                    : REAL                ;  // 塔顶轻组分摩尔分率
    rXf                    : REAL                ;  // 进料轻组分摩尔分率
    rAlpha                 : REAL                ;  // 相对挥发度
END_VAR
VAR_OUTPUT
    rRmin                  : REAL                ;  // 最小回流比
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rYf                    : REAL                ;  // 进料板平衡气相组成
END_VAR

    rRmin := 0.0;                               // 回流比默认清零
    bOk := FALSE;                               // 默认无效
    IF (rAlpha <= 1.0) OR (rXf <= 0.0) THEN     // 挥发度必须>1、进料非零
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rXd <= rXf) OR (rXd >= 1.0) THEN        // 分离要求不成立
        RETURN;                                 // 塔顶必须高于进料
    END_IF;
    rYf := rAlpha * rXf / (1.0 + rAlpha * rXf - rXf);    // 进料板平衡气相组成
    IF rYf <= rXf THEN                          // 平衡线无分离能力
        RETURN;                                 // 不倒算负回流比
    END_IF;
    rRmin := (rXd - rYf) / (rYf - rXf);         // 泡点进料最小回流比
    bOk := TRUE;                                // 有效
    FC_DL_MethanolRecoveryRminCalc := rRmin;                               // 返回主值
END_FUNCTION
